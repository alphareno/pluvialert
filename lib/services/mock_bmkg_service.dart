// lib/services/mock_bmkg_service.dart
// ⚠️  HANYA UNTUK DEVELOPMENT / TESTING
// Ganti BmkgService() dengan MockBmkgService() di firebase_service.dart saat dev
// Hapus file ini sebelum submit PKM atau production build

import '../models/weather_data.dart';
import 'dart:math';

class MockBmkgService {
  static final MockBmkgService _instance = MockBmkgService._internal();
  factory MockBmkgService() => _instance;
  MockBmkgService._internal();

  final _rng = Random();

  // ── Skenario mock yang bisa dipilih untuk demo ──────────────────────────────
  MockScenario _scenario = MockScenario.normal;

  void setScenario(MockScenario s) => _scenario = s;

  Future<WeatherData> fetchWeather(double lat, double lon) async {
    // Simulasi network delay
    await Future.delayed(Duration(milliseconds: 400 + _rng.nextInt(600)));

    return switch (_scenario) {
      MockScenario.normal    => _normalWeather(),
      MockScenario.heavyRain => _heavyRainWeather(),
      MockScenario.flood     => _floodWeather(),
      MockScenario.bmkgAlert => _bmkgAlertWeather(),
      MockScenario.offline   => WeatherData.offline(),
    };
  }

  Future<Map<String, dynamic>> fetchEmergencyAlerts() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_scenario == MockScenario.bmkgAlert || _scenario == MockScenario.flood) {
      return {
        'hasAlert': true,
        'message': 'BMKG: Waspada hujan lebat disertai petir di Kota Malang. '
            'Potensi banjir di area dataran rendah.',
        'level': _scenario == MockScenario.flood ? 'DARURAT' : 'WASPADA',
      };
    }
    return {'hasAlert': false, 'message': null};
  }

  // ─────────────────────────────────────────────────────────────────────────
  WeatherData _normalWeather() => WeatherData(
    rainfallMmPerHour: _rng.nextDouble() * 3,        // 0–3 mm/jam
    rainfallMmNext2Hours: _rng.nextDouble() * 5,
    humidity: 65 + _rng.nextDouble() * 15,           // 65–80%
    temperature: 24 + _rng.nextDouble() * 4,         // 24–28°C
    weatherCondition: 'Cerah Berawan',
    windDirection: 'SE',
    windSpeedKmh: 5 + _rng.nextDouble() * 10,
    hasBmkgAlert: false,
    timestamp: DateTime.now(),
  );

  WeatherData _heavyRainWeather() => WeatherData(
    rainfallMmPerHour: 12 + _rng.nextDouble() * 8,   // 12–20 mm/jam
    rainfallMmNext2Hours: 15 + _rng.nextDouble() * 10,
    humidity: 88 + _rng.nextDouble() * 8,
    temperature: 21 + _rng.nextDouble() * 3,
    weatherCondition: 'Hujan Lebat',
    windDirection: 'W',
    windSpeedKmh: 20 + _rng.nextDouble() * 15,
    hasBmkgAlert: false,
    timestamp: DateTime.now(),
  );

  WeatherData _floodWeather() => WeatherData(
    rainfallMmPerHour: 28 + _rng.nextDouble() * 12,  // 28–40 mm/jam
    rainfallMmNext2Hours: 35 + _rng.nextDouble() * 15,
    humidity: 95 + _rng.nextDouble() * 5,
    temperature: 19 + _rng.nextDouble() * 2,
    weatherCondition: 'Hujan Sangat Lebat',
    windDirection: 'SW',
    windSpeedKmh: 35 + _rng.nextDouble() * 20,
    hasBmkgAlert: true,
    bmkgAlertMessage: 'Siaga Darurat Banjir Malang Raya',
    timestamp: DateTime.now(),
  );

  WeatherData _bmkgAlertWeather() => WeatherData(
    rainfallMmPerHour: 18 + _rng.nextDouble() * 5,
    rainfallMmNext2Hours: 22 + _rng.nextDouble() * 8,
    humidity: 91 + _rng.nextDouble() * 5,
    temperature: 20 + _rng.nextDouble() * 3,
    weatherCondition: 'Hujan Deras',
    windDirection: 'W',
    windSpeedKmh: 25 + _rng.nextDouble() * 10,
    hasBmkgAlert: true,
    bmkgAlertMessage: 'BMKG: Waspada hujan lebat dan angin kencang Kota Malang',
    timestamp: DateTime.now(),
  );
}

enum MockScenario {
  normal,     // Cuaca cerah, risiko aman
  heavyRain,  // Hujan lebat, risiko waspada
  flood,      // Banjir darurat, BMKG alert aktif
  bmkgAlert,  // BMKG warning aktif, risiko waspada
  offline,    // Simulasi kondisi offline
}
