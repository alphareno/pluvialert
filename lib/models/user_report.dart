// lib/models/user_report.dart
import 'package:uuid/uuid.dart';

class UserReport {
  final String id;
  final double lat;
  final double lon;
  final String locationName;
  final String description;
  final String? photoUrl;
  final double waterLevelEstimateCm;
  final DateTime createdAt;
  final String userId;
  bool isVerified;

  UserReport({
    String? id,
    required this.lat,
    required this.lon,
    required this.locationName,
    required this.description,
    this.photoUrl,
    required this.waterLevelEstimateCm,
    required this.createdAt,
    required this.userId,
    this.isVerified = false,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'lat': lat,
    'lon': lon,
    'locationName': locationName,
    'description': description,
    'photoUrl': photoUrl,
    'waterLevelEstimateCm': waterLevelEstimateCm,
    'createdAt': createdAt.toIso8601String(),
    'userId': userId,
    'isVerified': isVerified,
  };

  factory UserReport.fromJson(Map<String, dynamic> json) => UserReport(
    id: json['id']?.toString(),
    lat: (json['lat'] as num).toDouble(),
    lon: (json['lon'] as num).toDouble(),
    locationName: json['locationName']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    photoUrl: json['photoUrl']?.toString(),
    waterLevelEstimateCm: (json['waterLevelEstimateCm'] as num?)?.toDouble() ?? 0,
    createdAt: json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
        : DateTime.now(),
    userId: json['userId']?.toString() ?? 'anonymous',
    isVerified: json['isVerified'] as bool? ?? false,
  );
}
