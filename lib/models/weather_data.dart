// lib/models/weather_data.dart
class WeatherData {
  final double rainfallMmPerHour;
  final double rainfallMmNext2Hours;
  final double humidity;
  final double temperature;
  final String weatherCondition;
  final String windDirection;
  final double windSpeedKmh;
  final bool hasBmkgAlert;
  final String? bmkgAlertMessage;
  final DateTime timestamp;
  final bool isFromCache;

  const WeatherData({
    required this.rainfallMmPerHour,
    required this.rainfallMmNext2Hours,
    required this.humidity,
    required this.temperature,
    required this.weatherCondition,
    required this.windDirection,
    required this.windSpeedKmh,
    required this.hasBmkgAlert,
    this.bmkgAlertMessage,
    required this.timestamp,
    this.isFromCache = false,
  });

  bool get isHeavyRain => rainfallMmPerHour > 10.0;
  bool get isVeryHeavyRain => rainfallMmPerHour > 20.0;

  List<double> get mlFeatureVector => [
    rainfallMmPerHour,
    rainfallMmNext2Hours,
    humidity / 100.0,
    temperature / 40.0,
    windSpeedKmh / 100.0,
    hasBmkgAlert ? 1.0 : 0.0,
  ];

  Map<String, dynamic> toJson() => {
    'rainfallMmPerHour': rainfallMmPerHour,
    'rainfallMmNext2Hours': rainfallMmNext2Hours,
    'humidity': humidity,
    'temperature': temperature,
    'weatherCondition': weatherCondition,
    'windDirection': windDirection,
    'windSpeedKmh': windSpeedKmh,
    'hasBmkgAlert': hasBmkgAlert,
    'bmkgAlertMessage': bmkgAlertMessage,
    'timestamp': timestamp.toIso8601String(),
    'isFromCache': isFromCache,
  };

  factory WeatherData.fromJson(Map<String, dynamic> json) => WeatherData(
    rainfallMmPerHour: (json['rainfallMmPerHour'] as num?)?.toDouble() ?? 0.0,
    rainfallMmNext2Hours: (json['rainfallMmNext2Hours'] as num?)?.toDouble() ?? 0.0,
    humidity: (json['humidity'] as num?)?.toDouble() ?? 0.0,
    temperature: (json['temperature'] as num?)?.toDouble() ?? 27.0,
    weatherCondition: json['weatherCondition'] as String? ?? 'Cerah',
    windDirection: json['windDirection'] as String? ?? 'N',
    windSpeedKmh: (json['windSpeedKmh'] as num?)?.toDouble() ?? 0.0,
    hasBmkgAlert: json['hasBmkgAlert'] as bool? ?? false,
    bmkgAlertMessage: json['bmkgAlertMessage'] as String?,
    timestamp: DateTime.parse(json['timestamp'] as String),
    isFromCache: json['isFromCache'] as bool? ?? false,
  );

  factory WeatherData.offline() => WeatherData(
    rainfallMmPerHour: 0,
    rainfallMmNext2Hours: 0,
    humidity: 70,
    temperature: 26,
    weatherCondition: 'Data offline',
    windDirection: 'N',
    windSpeedKmh: 0,
    hasBmkgAlert: false,
    timestamp: DateTime.now(),
    isFromCache: true,
  );
}
