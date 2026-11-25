// lib/models/risk_assessment.dart
// Model utama hasil penilaian risiko banjir dari pipeline ML + LLM

class RiskAssessment {
  final String id;
  final String floodPointId;
  final String floodPointName;
  final String riskLevel;        // 'safe' | 'warning' | 'danger'
  final double confidence;       // 0.0 – 1.0
  final String llmMessage;       // Plain language dari Claude
  final String llmAction;        // Rekomendasi aksi konkret
  final RiskWeatherSnapshot weather;
  final DateTime generatedAt;
  final bool isFromCache;
  final bool isMock;
  final String? nearestBpbdName;
  final String? nearestBpbdPhone;
  final double? distanceToBpbdKm;

  const RiskAssessment({
    required this.id,
    required this.floodPointId,
    required this.floodPointName,
    required this.riskLevel,
    required this.confidence,
    required this.llmMessage,
    required this.llmAction,
    required this.weather,
    required this.generatedAt,
    this.isFromCache = false,
    this.isMock = false,
    this.nearestBpbdName,
    this.nearestBpbdPhone,
    this.distanceToBpbdKm,
  });

  // Colour value untuk UI
  int get riskColorValue {
    switch (riskLevel) {
      case 'danger':  return 0xFFB71C1C;
      case 'warning': return 0xFFE65100;
      default:        return 0xFF2E7D32;
    }
  }

  int get riskLightColorValue {
    switch (riskLevel) {
      case 'danger':  return 0xFFF44336;
      case 'warning': return 0xFFFF9800;
      default:        return 0xFF4CAF50;
    }
  }

  String get riskLabel {
    switch (riskLevel) {
      case 'danger':  return 'DARURAT';
      case 'warning': return 'WASPADA';
      default:        return 'AMAN';
    }
  }

  String get riskEmoji {
    switch (riskLevel) {
      case 'danger':  return '🚨';
      case 'warning': return '⚠️';
      default:        return '✅';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'floodPointId': floodPointId,
    'floodPointName': floodPointName,
    'riskLevel': riskLevel,
    'confidence': confidence,
    'llmMessage': llmMessage,
    'llmAction': llmAction,
    'weather': weather.toJson(),
    'generatedAt': generatedAt.toIso8601String(),
    'isFromCache': isFromCache,
    'isMock': isMock,
    'nearestBpbdName': nearestBpbdName,
    'nearestBpbdPhone': nearestBpbdPhone,
    'distanceToBpbdKm': distanceToBpbdKm,
  };

  factory RiskAssessment.fromJson(Map<String, dynamic> json) => RiskAssessment(
    id: json['id']?.toString() ?? json['floodPointId']?.toString() ?? '',
    floodPointId: json['floodPointId']?.toString() ?? '',
    floodPointName: json['floodPointName']?.toString() ?? '',
    riskLevel: json['riskLevel']?.toString() ?? 'safe',
    confidence: (json['confidence'] as num?)?.toDouble() ?? 0.5,
    llmMessage: json['llmMessage']?.toString() ?? '',
    llmAction: json['llmAction']?.toString() ?? '',
    weather: RiskWeatherSnapshot.fromJson(
      Map<String, dynamic>.from(json['weather'] ?? {})),
    generatedAt: json['generatedAt'] != null
        ? DateTime.tryParse(json['generatedAt']) ?? DateTime.now()
        : DateTime.now(),
    isFromCache: json['isFromCache'] as bool? ?? false,
    isMock: json['isMock'] as bool? ?? false,
    nearestBpbdName: json['nearestBpbdName']?.toString(),
    nearestBpbdPhone: json['nearestBpbdPhone']?.toString(),
    distanceToBpbdKm: (json['distanceToBpbdKm'] as num?)?.toDouble(),
  );
}

// Snapshot cuaca saat penilaian dibuat
class RiskWeatherSnapshot {
  final double rainfallMmPerHour;
  final double rainfallForecast2h;
  final double humidity;
  final bool hasBmkgAlert;

  const RiskWeatherSnapshot({
    required this.rainfallMmPerHour,
    required this.rainfallForecast2h,
    required this.humidity,
    required this.hasBmkgAlert,
  });

  Map<String, dynamic> toJson() => {
    'rainfallMmPerHour': rainfallMmPerHour,
    'rainfallForecast2h': rainfallForecast2h,
    'humidity': humidity,
    'hasBmkgAlert': hasBmkgAlert,
  };

  factory RiskWeatherSnapshot.fromJson(Map<String, dynamic> json) =>
    RiskWeatherSnapshot(
      rainfallMmPerHour: (json['rainfallMmPerHour'] as num?)?.toDouble() ?? 0,
      rainfallForecast2h: (json['rainfallForecast2h'] as num?)?.toDouble() ?? 0,
      humidity: (json['humidity'] as num?)?.toDouble() ?? 70,
      hasBmkgAlert: json['hasBmkgAlert'] as bool? ?? false,
    );
}

// Input features untuk ML inference
class RiskFeatures {
  final double rainfallMmPerHour;
  final double rainfallMmPerDay;
  final double humidity;
  final double distanceToNearestFloodPointMeters;
  final double bmkgWarningLevel; // 0.0 = none, 0.5 = watch, 1.0 = warning
  final int hourOfDay;

  const RiskFeatures({
    required this.rainfallMmPerHour,
    required this.rainfallMmPerDay,
    required this.humidity,
    required this.distanceToNearestFloodPointMeters,
    required this.bmkgWarningLevel,
    required this.hourOfDay,
  });

  List<double> toNormalizedList() => [
    (rainfallMmPerHour / 100).clamp(0.0, 1.0),
    (rainfallMmPerDay / 200).clamp(0.0, 1.0),
    (humidity / 100).clamp(0.0, 1.0),
    (1.0 - (distanceToNearestFloodPointMeters / 5000)).clamp(0.0, 1.0),
    bmkgWarningLevel,
    (hourOfDay / 23).clamp(0.0, 1.0),
  ];
}
