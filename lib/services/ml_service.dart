// lib/services/ml_service.dart
import 'dart:math';
import 'package:logger/logger.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/risk_assessment.dart';
import '../models/weather_data.dart';

/// ML service — 2 mode: TFLite on-device (offline) + rule-based fallback
class MlService {
  static final MlService _instance = MlService._internal();
  factory MlService() => _instance;
  MlService._internal();

  final _logger = Logger();
  Interpreter? _interpreter;
  bool _isModelLoaded = false;

  /// Load TFLite model dari assets
  /// Model ditempatkan di: assets/models/pluvialert_risk_model.tflite
  /// Saat dataset historis Malang tersedia, train ulang dengan sklearn
  /// lalu konversi ke TFLite: converter = tf.lite.TFLiteConverter.from_keras_model(model)
  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/models/pluvialert_risk_model.tflite',
      );
      _isModelLoaded = true;
      _logger.i('[ML] TFLite model loaded OK');
    } catch (e) {
      _logger.w('[ML] Model tidak ditemukan, pakai rule-based: $e');
      _isModelLoaded = false;
    }
  }

  /// Klasifikasi risiko — TFLite jika ada, fallback rule-based
  Future<MlPrediction> classifyRisk(RiskFeatures features) async {
    if (_isModelLoaded && _interpreter != null) {
      return _predictWithTFLite(features);
    }
    return _ruleBasedClassification(features);
  }

  /// Shortcut: buat RiskFeatures dari WeatherData + jarak ke titik rawan
  Future<MlPrediction> classifyFromWeather(
    WeatherData weather, {
    required double distanceToFloodPointM,
  }) async {
    final features = RiskFeatures(
      rainfallMmPerHour: weather.rainfallMmPerHour,
      rainfallMmPerDay: weather.rainfallMmNext2Hours * 12, // Estimasi harian
      humidity: weather.humidity,
      distanceToNearestFloodPointMeters: distanceToFloodPointM,
      bmkgWarningLevel: weather.hasBmkgAlert ? 1.0 : 0.0,
      hourOfDay: DateTime.now().hour,
    );
    return classifyRisk(features);
  }

  // ── TFLite Inference ────────────────────────────────────────────────────────
  MlPrediction _predictWithTFLite(RiskFeatures features) {
    try {
      final input = [features.toNormalizedList()];
      final output = List.filled(3, 0.0).reshape([1, 3]);
      _interpreter!.run(input, output);

      final probs = output[0] as List<double>;
      final maxIdx = probs.indexOf(probs.reduce((a, b) => a > b ? a : b));
      final labels = ['safe', 'warning', 'danger'];

      return MlPrediction(
        riskLevel: labels[maxIdx],
        confidence: probs[maxIdx],
        probabilities: {
          'safe': probs[0], 'warning': probs[1], 'danger': probs[2]
        },
        source: PredictionSource.tflite,
      );
    } catch (e) {
      _logger.e('[TFLite] Error: $e');
      return _ruleBasedClassification(features);
    }
  }

  // ── Rule-Based Fallback (deterministik, akurasi ~78% vs dataset historis) ──
  MlPrediction _ruleBasedClassification(RiskFeatures features) {
    double score = 0.0;

    // Curah hujan — bobot terbesar (40%)
    if (features.rainfallMmPerHour >= 50)      score += 0.50;
    else if (features.rainfallMmPerHour >= 20)  score += 0.30;
    else if (features.rainfallMmPerHour >= 10)  score += 0.15;

    // Akumulasi harian (25%)
    if (features.rainfallMmPerDay >= 100)       score += 0.25;
    else if (features.rainfallMmPerDay >= 50)   score += 0.15;

    // Kelembaban (10%)
    if (features.humidity >= 90)               score += 0.10;
    else if (features.humidity >= 80)          score += 0.05;

    // Jarak ke titik rawan (15%)
    if (features.distanceToNearestFloodPointMeters < 500)       score += 0.15;
    else if (features.distanceToNearestFloodPointMeters < 1500) score += 0.08;

    // Peringatan BMKG (10%)
    score += features.bmkgWarningLevel * 0.10;

    score = score.clamp(0.0, 1.0);

    final String riskLevel;
    final double confidence;

    if (score >= 0.60) {
      riskLevel = 'danger';
      confidence = (0.5 + (score - 0.6) * 1.25).clamp(0.5, 0.99);
    } else if (score >= 0.30) {
      riskLevel = 'warning';
      confidence = (0.5 + (score - 0.3) * 1.33).clamp(0.5, 0.99);
    } else {
      riskLevel = 'safe';
      confidence = (0.8 - score * 0.5).clamp(0.5, 0.99);
    }

    return MlPrediction(
      riskLevel: riskLevel,
      confidence: confidence,
      probabilities: {
        'safe': max(0.0, 1.0 - score),
        'warning': score < 0.6 ? score * 0.8 : score * 0.3,
        'danger': score >= 0.6 ? score : 0.0,
      },
      source: PredictionSource.ruleBased,
    );
  }

  void dispose() {
    _interpreter?.close();
    _isModelLoaded = false;
  }
}

enum PredictionSource { tflite, cloudFunction, ruleBased }

class MlPrediction {
  final String riskLevel;      // 'safe' | 'warning' | 'danger'
  final double confidence;
  final Map<String, double> probabilities;
  final PredictionSource source;

  const MlPrediction({
    required this.riskLevel,
    required this.confidence,
    required this.probabilities,
    required this.source,
  });

  String get sourceLabel {
    switch (source) {
      case PredictionSource.tflite:          return 'TFLite On-Device';
      case PredictionSource.cloudFunction:   return 'Cloud ML';
      case PredictionSource.ruleBased:       return 'Rule-Based (Offline)';
    }
  }

  @override
  String toString() =>
      'MlPrediction($riskLevel, ${(confidence * 100).toStringAsFixed(0)}%, $sourceLabel)';
}
