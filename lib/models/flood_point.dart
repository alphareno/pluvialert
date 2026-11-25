// lib/models/flood_point.dart
import 'dart:math' as math;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'risk_level.dart';

class FloodPoint {
  final String id;
  final String name;
  final String description;
  final LatLng location;
  final int historicalFloodCount;
  final double maxWaterLevelCm;
  final double drainageCapacityM3s;
  RiskLevel currentRisk;
  DateTime? lastUpdated;

  FloodPoint({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.historicalFloodCount,
    required this.maxWaterLevelCm,
    required this.drainageCapacityM3s,
    this.currentRisk = RiskLevel.safe,
    this.lastUpdated,
  });

  double get lat => location.latitude;
  double get lon => location.longitude;

  /// Jarak ke koordinat lain dalam meter (Haversine)
  double distanceTo(double userLat, double userLon) {
    const R = 6371000.0;
    final dLat = _rad(location.latitude - userLat);
    final dLon = _rad(location.longitude - userLon);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(userLat)) *
            math.cos(_rad(location.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return R * 2 * math.asin(math.sqrt(a.toDouble()));
  }

  double _rad(double deg) => deg * math.pi / 180;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'lat': location.latitude,
    'lon': location.longitude,
    'historicalFloodCount': historicalFloodCount,
    'maxWaterLevelCm': maxWaterLevelCm,
    'drainageCapacityM3s': drainageCapacityM3s,
    'currentRisk': currentRisk.name,
    'lastUpdated': lastUpdated?.toIso8601String(),
  };

  factory FloodPoint.fromJson(Map<String, dynamic> json) => FloodPoint(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    location: LatLng(
      (json['lat'] as num).toDouble(),
      (json['lon'] as num).toDouble(),
    ),
    historicalFloodCount: (json['historicalFloodCount'] as num?)?.toInt() ?? 0,
    maxWaterLevelCm: (json['maxWaterLevelCm'] as num?)?.toDouble() ?? 0,
    drainageCapacityM3s: (json['drainageCapacityM3s'] as num?)?.toDouble() ?? 1,
    currentRisk: RiskLevel.fromString(json['currentRisk'] ?? 'safe'),
    lastUpdated: json['lastUpdated'] != null
        ? DateTime.tryParse(json['lastUpdated'])
        : null,
  );
}
