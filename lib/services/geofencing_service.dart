// lib/services/geofencing_service.dart
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:logger/logger.dart';
import '../config/app_config.dart';
import '../models/flood_point.dart';
import '../models/risk_level.dart';
import 'notification_service.dart';

class GeofencingService {
  static final GeofencingService _instance = GeofencingService._internal();
  factory GeofencingService() => _instance;
  GeofencingService._internal();

  final _logger = Logger();
  StreamSubscription<Position>? _positionSub;
  final _activeGeofences = <String>{}; // IDs titik yang sedang aktif
  bool _isRunning = false;

  // Callback saat masuk geofence
  Function(FloodPoint point, RiskLevel risk)? onGeofenceEnter;
  Function(FloodPoint point)? onGeofenceExit;

  void start(List<FloodPoint> floodPoints) {
    if (_isRunning) return;
    _isRunning = true;
    _logger.d('Geofencing started for ${floodPoints.length} titik');

    _positionSub = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 200, // Cek tiap 200m pergerakan
      ),
    ).listen(
      (position) {
        _checkGeofences(position, floodPoints);
      },
      onError: (e) {
        _logger.w('Geofencing position error (diabaikan): $e');
      },
      cancelOnError: false, // Jangan stop geofencing saat error sementara
    );
  }

  void stop() {
    _positionSub?.cancel();
    _isRunning = false;
    _activeGeofences.clear();
    _logger.d('Geofencing stopped');
  }

  void _checkGeofences(Position userPos, List<FloodPoint> points) {
    for (final point in points) {
      final distanceM = Geolocator.distanceBetween(
        userPos.latitude,
        userPos.longitude,
        point.lat,
        point.lon,
      );

      final isInsideRadius = distanceM <= AppConfig.geofenceRadiusMeter;
      final wasInside = _activeGeofences.contains(point.id);

      if (isInsideRadius && !wasInside) {
        // Masuk geofence
        _activeGeofences.add(point.id);
        _logger.d('Masuk geofence: ${point.name} (${distanceM.toInt()}m)');
        _onEnterGeofence(point);
      } else if (!isInsideRadius && wasInside) {
        // Keluar geofence
        _activeGeofences.remove(point.id);
        _logger.d('Keluar geofence: ${point.name}');
        onGeofenceExit?.call(point);
      }
    }
  }

  void _onEnterGeofence(FloodPoint point) {
    onGeofenceEnter?.call(point, point.currentRisk);

    // Kirim notifikasi hanya jika risiko waspada/darurat
    if (point.currentRisk != RiskLevel.safe) {
      final llmMsg = _getFallbackMessage(point);
      NotificationService().sendGeofenceAlert(
        floodPointName: point.name,
        riskLevel: point.currentRisk.name,
        llmMessage: llmMsg,
      );
    }
  }

  String _getFallbackMessage(FloodPoint point) {
    switch (point.currentRisk) {
      case RiskLevel.danger:
        return '🚨 Anda memasuki area ${point.name} yang BANJIR. Segera cari jalur evakuasi!';
      case RiskLevel.warning:
        return '⚠️ Anda dekat ${point.name}. Waspada kemungkinan banjir. Hindari jalan rendah.';
      case RiskLevel.safe:
        return '✅ Area ${point.name} aman saat ini.';
    }
  }

  List<String> get activeGeofenceIds => _activeGeofences.toList();
  bool get isRunning => _isRunning;
}
