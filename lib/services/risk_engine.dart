// lib/services/risk_engine.dart
// Orkestrasi pipeline: BMKG → ML → Cloud Function (LLM) → RiskAssessment
import 'package:logger/logger.dart';
import '../models/risk_assessment.dart';
import '../models/weather_data.dart';
import '../config/app_config.dart';
import 'bmkg_service.dart';
import 'firebase_service.dart';
import 'ml_service.dart';
import 'cache_service.dart';

class RiskEngine {
  static final RiskEngine _instance = RiskEngine._internal();
  factory RiskEngine() => _instance;
  RiskEngine._internal();

  final _logger = Logger();
  final _bmkg = BmkgService();
  final _firebase = FirebaseService();
  final _ml = MlService();

  /// Pipeline lengkap: untuk satu titik rawan
  /// 1. Fetch BMKG  2. ML classify  3. Cloud Function LLM  4. Return assessment
  Future<RiskAssessment?> assessPoint({
    required String floodPointId,
    required String floodPointName,
    required double lat,
    required double lon,
    required int historicalFloodCount,
    required double maxWaterLevelCm,
    required double drainageCapacityM3s,
  }) async {
    try {
      // 1. Cuaca dari BMKG
      final weather = await _bmkg.fetchWeather(lat, lon);

      // 2. ML offline sebagai sanity check (tidak menggantikan Cloud Function)
      final mlLocal = await _ml.classifyFromWeather(
        weather,
        distanceToFloodPointM: 0,
      );
      _logger.d('[RiskEngine] $floodPointName: local ML = ${mlLocal.riskLevel}');

      // 3. Cloud Function (ML + LLM)
      final result = await _firebase.assessRisk(
        lat: lat, lon: lon,
        weather: weather,
        floodPointId: floodPointId,
        floodPointName: floodPointName,
        historicalFloodCount: historicalFloodCount,
        maxWaterLevelCm: maxWaterLevelCm,
        drainageCapacityM3s: drainageCapacityM3s,
      );

      if (result != null) {
        return RiskAssessment.fromJson(result);
      }

      // 4. Fallback: buat assessment dari ML lokal saja
      _logger.w('[RiskEngine] Cloud Function gagal, pakai ML lokal');
      return _buildOfflineAssessment(
        floodPointId: floodPointId,
        floodPointName: floodPointName,
        mlPrediction: mlLocal,
        weather: weather,
      );
    } catch (e) {
      _logger.e('[RiskEngine] Error: $e');
      return null;
    }
  }

  RiskAssessment _buildOfflineAssessment({
    required String floodPointId,
    required String floodPointName,
    required MlPrediction mlPrediction,
    required WeatherData weather,
  }) {
    final msg = switch (mlPrediction.riskLevel) {
      'danger'  => '🚨 Potensi banjir tinggi di $floodPointName. Segera evakuasi ke posko BPBD.',
      'warning' => '⚠️ Waspada hujan deras di $floodPointName. Hindari jalan rendah.',
      _         => '✅ Area $floodPointName aman. Tetap pantau kondisi cuaca.',
    };
    final action = switch (mlPrediction.riskLevel) {
      'danger'  => '🚨 Hubungi BPBD: 0341-325985. Evakuasi segera!',
      'warning' => '⚠️ Siapkan tas darurat. Pantau terus PLUVIALERT.',
      _         => '✅ Kondisi normal. Update tiap 15 menit.',
    };

    return RiskAssessment(
      id: '$floodPointId-${DateTime.now().millisecondsSinceEpoch}',
      floodPointId: floodPointId,
      floodPointName: floodPointName,
      riskLevel: mlPrediction.riskLevel,
      confidence: mlPrediction.confidence,
      llmMessage: msg,
      llmAction: action,
      weather: RiskWeatherSnapshot(
        rainfallMmPerHour: weather.rainfallMmPerHour,
        rainfallForecast2h: weather.rainfallMmNext2Hours,
        humidity: weather.humidity,
        hasBmkgAlert: weather.hasBmkgAlert,
      ),
      generatedAt: DateTime.now(),
      isFromCache: weather.isFromCache,
      nearestBpbdName: 'BPBD Kota Malang',
      nearestBpbdPhone: '0341-325985',
    );
  }
}
