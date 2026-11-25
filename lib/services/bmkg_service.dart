// lib/services/bmkg_service.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import '../config/app_config.dart';
import '../config/dev_config.dart';
import 'mock_bmkg_service.dart';
import '../models/weather_data.dart';
import 'cache_service.dart';

class BmkgService {
  static final BmkgService _instance = BmkgService._internal();
  factory BmkgService() => _instance;
  BmkgService._internal();

  final _logger = Logger();
  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Accept': 'application/json'},
  ));

  /// Fetch cuaca untuk koordinat tertentu
  /// Endpoint: GET /cuaca/{lat},{lon}
  Future<WeatherData> fetchWeather(double lat, double lon) async {
    // Dev mode: gunakan mock data
    if (DevConfig.isDevMode) {
      final mockSvc = MockBmkgService();
      switch (DevConfig.mockScenario) {
        case 'flood':     mockSvc.setScenario(MockScenario.flood); break;
        case 'heavyRain': mockSvc.setScenario(MockScenario.heavyRain); break;
        case 'bmkgAlert': mockSvc.setScenario(MockScenario.bmkgAlert); break;
        case 'offline':   mockSvc.setScenario(MockScenario.offline); break;
        default:          mockSvc.setScenario(MockScenario.normal);
      }
      return mockSvc.fetchWeather(lat, lon);
    }

    final cacheKey = 'weather_${lat.toStringAsFixed(3)}_${lon.toStringAsFixed(3)}';

    try {
      final url = '${AppConfig.bmkgBaseUrl}/cuaca/$lat,$lon';
      _logger.d('BMKG fetch: $url');

      final response = await _dio.get(
        url,
        queryParameters: {
          if (AppConfig.bmkgApiKey.isNotEmpty) 'apiKey': AppConfig.bmkgApiKey,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data is String
            ? json.decode(response.data)
            : response.data;

        final weather = _parseBmkgResponse(data, lat, lon);
        await CacheService().saveWeather(cacheKey, weather);
        return weather;
      }
      throw Exception('BMKG HTTP ${response.statusCode}');
    } on DioException catch (e) {
      _logger.w('BMKG offline, pakai cache: ${e.message}');
      final cached = await CacheService().loadWeather(cacheKey);
      return cached ?? WeatherData.offline();
    } catch (e) {
      _logger.e('BMKG error: $e');
      final cached = await CacheService().loadWeather(cacheKey);
      return cached ?? WeatherData.offline();
    }
  }

  /// Fetch status peringatan darurat BMKG
  /// Endpoint: GET /peringatan
  Future<Map<String, dynamic>> fetchEmergencyAlerts() async {
    try {
      final response = await _dio.get(
        '${AppConfig.bmkgBaseUrl}/peringatan',
        queryParameters: {
          'wilayah': 'malang',
          if (AppConfig.bmkgApiKey.isNotEmpty) 'apiKey': AppConfig.bmkgApiKey,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data is String
            ? json.decode(response.data)
            : response.data;
        return _parseAlertResponse(data);
      }
      return {'hasAlert': false, 'message': null};
    } catch (e) {
      _logger.w('Alert fetch failed: $e');
      return {'hasAlert': false, 'message': null};
    }
  }

  WeatherData _parseBmkgResponse(Map<String, dynamic> data, double lat, double lon) {
    // Struktur response BMKG OpenData
    // data.data[0].cuaca[jam_terdekat]
    try {
      final cuacaList = data['data']?[0]?['cuaca'] as List?;
      final now = DateTime.now();

      Map<String, dynamic> currentHour = {};
      Map<String, dynamic> nextTwoHour = {};

      if (cuacaList != null && cuacaList.isNotEmpty) {
        // Cari data jam terdekat
        for (final hour in cuacaList.expand((e) => e as List)) {
          final dt = DateTime.tryParse(hour['local_datetime'] ?? '');
          if (dt != null && dt.isAfter(now.subtract(const Duration(hours: 1)))) {
            if (currentHour.isEmpty) currentHour = Map<String, dynamic>.from(hour);
            else if (nextTwoHour.isEmpty && dt.isAfter(now.add(const Duration(hours: 1)))) {
              nextTwoHour = Map<String, dynamic>.from(hour);
              break;
            }
          }
        }
      }

      return WeatherData(
        rainfallMmPerHour: _parseDouble(currentHour['tp'] ?? currentHour['rain'] ?? 0),
        rainfallMmNext2Hours: _parseDouble(nextTwoHour['tp'] ?? nextTwoHour['rain'] ?? 0),
        humidity: _parseDouble(currentHour['hu'] ?? currentHour['humidity'] ?? 70),
        temperature: _parseDouble(currentHour['t'] ?? currentHour['temperature'] ?? 26),
        weatherCondition: currentHour['weather_desc'] ?? currentHour['cuaca_desc'] ?? 'Cerah',
        windDirection: currentHour['wd_to'] ?? 'N',
        windSpeedKmh: _parseDouble(currentHour['ws'] ?? 0),
        hasBmkgAlert: false,
        timestamp: now,
      );
    } catch (e) {
      _logger.e('Parse BMKG gagal: $e');
      return WeatherData.offline();
    }
  }

  Map<String, dynamic> _parseAlertResponse(Map<String, dynamic> data) {
    try {
      final alerts = data['data'] as List? ?? [];
      final malangAlert = alerts.firstWhere(
        (a) => (a['wilayah'] ?? '').toString().toLowerCase().contains('malang'),
        orElse: () => null,
      );
      if (malangAlert != null) {
        return {
          'hasAlert': true,
          'message': malangAlert['keterangan'] ?? malangAlert['description'],
          'level': malangAlert['level'],
        };
      }
    } catch (_) {}
    return {'hasAlert': false, 'message': null};
  }

  double _parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is double) return val;
    if (val is int) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }
}
