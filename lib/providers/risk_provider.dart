// lib/providers/risk_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../config/app_config.dart';
import '../models/flood_point.dart';
import '../models/risk_level.dart';
import '../models/risk_assessment.dart';
import '../models/weather_data.dart';
import '../services/bmkg_service.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';
import '../services/geofencing_service.dart';
import '../services/notification_service.dart';

// ─── State ────────────────────────────────────────────────────────────────────
class RiskState {
  final List<FloodPoint> floodPoints;
  final WeatherData? weather;
  final Map<String, RiskAssessment> assessments;
  final bool isLoading;
  final String? error;
  final Position? userPosition;
  final bool isOffline;

  const RiskState({
    required this.floodPoints,
    this.weather,
    required this.assessments,
    this.isLoading = false,
    this.error,
    this.userPosition,
    this.isOffline = false,
  });

  RiskState copyWith({
    List<FloodPoint>? floodPoints,
    WeatherData? weather,
    Map<String, RiskAssessment>? assessments,
    bool? isLoading,
    String? error,
    Position? userPosition,
    bool? isOffline,
  }) => RiskState(
    floodPoints: floodPoints ?? this.floodPoints,
    weather: weather ?? this.weather,
    assessments: assessments ?? this.assessments,
    isLoading: isLoading ?? this.isLoading,
    error: error,
    userPosition: userPosition ?? this.userPosition,
    isOffline: isOffline ?? this.isOffline,
  );

  // Titik rawan terdekat dari posisi user
  FloodPoint? get nearestPoint {
    if (userPosition == null || floodPoints.isEmpty) return null;
    FloodPoint? nearest;
    double minDist = double.infinity;
    for (final p in floodPoints) {
      final d = Geolocator.distanceBetween(
        userPosition!.latitude, userPosition!.longitude, p.lat, p.lon);
      if (d < minDist) { minDist = d; nearest = p; }
    }
    return nearest;
  }

  // Status risiko terparah dari semua titik rawan
  String get overallRiskLevel {
    if (assessments.isEmpty) return 'safe';
    final levels = assessments.values.map((a) => a.riskLevel).toList();
    if (levels.contains('danger'))  return 'danger';
    if (levels.contains('warning')) return 'warning';
    return 'safe';
  }

  // Pesan LLM dari titik terdekat atau terparah
  String get overallLlmMessage {
    if (assessments.isEmpty) {
      return 'Sedang menganalisis kondisi banjir Kota Malang...';
    }
    // Prioritas: titik terdekat user
    final nearest = nearestPoint;
    if (nearest != null && assessments.containsKey(nearest.id)) {
      return assessments[nearest.id]!.llmMessage;
    }
    // Fallback: titik dengan risiko terparah
    final dangerA = assessments.values
        .where((a) => a.riskLevel == 'danger').firstOrNull;
    if (dangerA != null) return dangerA.llmMessage;
    return assessments.values.first.llmMessage;
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────
final riskProvider = StateNotifierProvider<RiskNotifier, RiskState>((ref) {
  return RiskNotifier();
});

class RiskNotifier extends StateNotifier<RiskState> {
  RiskNotifier() : super(RiskState(
    floodPoints: AppConfig.malangFloodHotspots,
    assessments: {},
  ));

  final _bmkg = BmkgService();
  final _firebase = FirebaseService();
  final _location = LocationService();
  final _geofencing = GeofencingService();

  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, error: null);

    // 1. Firebase anonymous auth
    await _firebase.signInAnonymously();

    // 2. Request lokasi
    final position = await _location.getCurrentPosition();
    if (position != null) {
      state = state.copyWith(userPosition: position);
    }

    // 3. Fetch + assess semua titik rawan
    await refresh();

    // 4. Start geofencing
    _startGeofencing();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final pos = state.userPosition;
      final lat = pos?.latitude  ?? AppConfig.malangCenter.latitude;
      final lon = pos?.longitude ?? AppConfig.malangCenter.longitude;

      // Fetch BMKG cuaca + peringatan darurat
      final weather    = await _bmkg.fetchWeather(lat, lon);
      final alertInfo  = await _bmkg.fetchEmergencyAlerts();

      // Merge BMKG alert ke WeatherData
      final merged = alertInfo['hasAlert'] == true
          ? WeatherData(
              rainfallMmPerHour:    weather.rainfallMmPerHour,
              rainfallMmNext2Hours: weather.rainfallMmNext2Hours,
              humidity:     weather.humidity,
              temperature:  weather.temperature,
              weatherCondition: weather.weatherCondition,
              windDirection: weather.windDirection,
              windSpeedKmh:  weather.windSpeedKmh,
              hasBmkgAlert:  true,
              bmkgAlertMessage: alertInfo['message']?.toString(),
              timestamp:    weather.timestamp,
              isFromCache:  weather.isFromCache,
            )
          : weather;

      state = state.copyWith(weather: merged, isOffline: weather.isFromCache);

      // Assess semua titik rawan secara paralel
      final futures = state.floodPoints.map((point) async {
        final result = await _firebase.assessRisk(
          lat: point.lat, lon: point.lon,
          weather: merged,
          floodPointId:         point.id,
          floodPointName:       point.name,
          historicalFloodCount: point.historicalFloodCount,
          maxWaterLevelCm:      point.maxWaterLevelCm,
          drainageCapacityM3s:  point.drainageCapacityM3s,
        );
        return MapEntry(point.id, result);
      });
      final results = await Future.wait(futures);

      final assessments = <String, RiskAssessment>{};
      for (final entry in results) {
        if (entry.value != null) {
          final a = RiskAssessment.fromJson(entry.value!);
          assessments[entry.key] = a;
          // Update risk level di FloodPoint model
          final point = state.floodPoints
              .firstWhere((p) => p.id == entry.key, orElse: () => state.floodPoints.first);
          point.currentRisk = RiskLevel.fromString(a.riskLevel);
        }
      }

      state = state.copyWith(assessments: assessments, isLoading: false);

      // Update lokasi user ke Firestore
      if (pos != null) {
        final token = await NotificationService().getToken();
        await _firebase.updateUserLocation(pos.latitude, pos.longitude, token);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Gagal memperbarui data: ${e.toString()}',
        isOffline: true,
      );
    }
  }

  void _startGeofencing() {
    _geofencing.onGeofenceEnter = (point, risk) {
      // Notifikasi ditangani oleh GeofencingService
    };
    _geofencing.start(state.floodPoints);
  }

  void updateUserPosition(Position position) {
    state = state.copyWith(userPosition: position);
    _firebase.updateUserLocation(position.latitude, position.longitude, null);
  }

  @override
  void dispose() {
    _geofencing.stop();
    super.dispose();
  }
}
