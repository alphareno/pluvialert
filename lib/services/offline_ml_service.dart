// lib/services/offline_ml_service.dart
// TFLite fallback saat Cloud Function tidak tersedia (offline mode)
// Model .tflite disediakan setelah dataset historis Malang tersedia.
// Sementara ini menggunakan rule-based classifier yang identik dengan backend.
import 'dart:math' as math;
import '../models/risk_level.dart';
import '../models/weather_data.dart';

class OfflineMlService {
  static final OfflineMlService _instance = OfflineMlService._internal();
  factory OfflineMlService() => _instance;
  OfflineMlService._internal();

  /// Klasifikasi risiko offline tanpa TFLite (rule-based).
  /// Saat model .tflite tersedia: ganti body ini dengan TFLite inference.
  /// Input: WeatherData + metadata titik rawan
  /// Output: {riskLevel, confidence}
  Map<String, dynamic> classify({
    required WeatherData weather,
    required int historicalFloodCount,
    required double maxWaterLevelCm,
    required double drainageCapacityM3s,
  }) {
    final features = weather.mlFeatureVector; // [rain, f2h, hum01, temp01, wind01, alert01]
    final rain = features[0];
    final f2h = features[1];
    final hum = features[2];
    final alert = features[5];

    // 5-tree voting (identik dengan backend)
    final votes = [
      _tree1(rain, f2h, hum, alert),
      _tree2(rain, f2h, hum),
      _tree3(rain, f2h, hum, alert, features[4]),
      _tree4(rain, f2h, alert),
      _tree5(rain, hum, alert, features[4]),
    ];

    final counts = [0, 0, 0];
    for (final v in votes) counts[v]++;
    final prediction = counts.indexOf(counts.reduce(math.max));
    final confidence = counts[prediction] / 5.0;

    return {
      'prediction': prediction,
      'confidence': confidence,
      'riskLevel': ['safe', 'warning', 'danger'][prediction],
    };
  }

  int _tree1(double rain, double f2h, double hum, double alert) {
    if (alert >= 0.5) return f2h > 15 ? 2 : rain > 8 ? 2 : 1;
    if (rain > 25) return 2;
    if (rain > 12) return hum > 0.88 ? 1 : 0;
    if (f2h > 20) return 1;
    return 0;
  }

  int _tree2(double rain, double f2h, double hum) {
    if (hum > 0.92 && rain > 10) return 2;
    if (hum > 0.85 && rain > 6) return f2h > 12 ? 2 : 1;
    if (rain > 20) return 2;
    if (f2h > 15 && hum > 0.80) return 1;
    return 0;
  }

  int _tree3(double rain, double f2h, double hum, double alert, double wind) {
    final score = rain * 0.35 + f2h * 0.30 + hum * 18 + alert * 16 + wind * 8;
    if (score > 24) return 2;
    if (score > 11) return 1;
    return 0;
  }

  int _tree4(double rain, double f2h, double alert) {
    if (f2h > 25 || (f2h > 15 && rain > 10)) return 2;
    if (f2h > 12 || (f2h > 8 && alert >= 0.5)) return 1;
    if (rain > 18) return 2;
    return 0;
  }

  int _tree5(double rain, double hum, double alert, double wind) {
    if (alert >= 0.5 && hum > 0.82) return 2;
    if (alert >= 0.5) return 1;
    if (rain > 22) return 2;
    if (hum > 0.95 || (rain > 10 && wind > 0.3)) return 1;
    return 0;
  }

  RiskLevel riskLevelFromPrediction(int prediction) {
    return RiskLevel.fromIndex(prediction);
  }
}
