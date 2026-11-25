// lib/services/mock_firebase_service.dart
// ⚠️  HANYA UNTUK DEVELOPMENT — hapus sebelum production

import 'dart:math';
import '../models/weather_data.dart';

class MockFirebaseService {
  static final MockFirebaseService _i = MockFirebaseService._();
  factory MockFirebaseService() => _i;
  MockFirebaseService._();

  final _rng = Random();

  /// Simulasi Cloud Function assessRisk — tidak butuh internet
  Future<Map<String, dynamic>?> assessRisk({
    required double lat, required double lon,
    required WeatherData weather,
    required String floodPointId, required String floodPointName,
    required int historicalFloodCount,
    required double maxWaterLevelCm,
    required double drainageCapacityM3s,
  }) async {
    // Simulasi latency Cloud Function
    await Future.delayed(Duration(milliseconds: 600 + _rng.nextInt(800)));

    // Jalankan ML rule-based lokal
    final features = weather.mlFeatureVector;
    final prediction = _classify(features);
    final riskLabels = ['safe', 'warning', 'danger'];
    final riskLevel = riskLabels[prediction];
    final confidence = 0.6 + _rng.nextDouble() * 0.35;

    // Mock LLM messages per skenario
    final messages = _getMockMessages(prediction, floodPointName);

    return {
      'floodPointId': floodPointId,
      'floodPointName': floodPointName,
      'riskLevel': riskLevel,
      'confidence': double.parse(confidence.toStringAsFixed(2)),
      'llmMessage': messages['message'],
      'llmAction': messages['action'],
      'weather': {
        'rainfallMmPerHour': weather.rainfallMmPerHour,
        'rainfallForecast2h': weather.rainfallMmNext2Hours,
        'humidity': weather.humidity,
        'hasBmkgAlert': weather.hasBmkgAlert,
      },
      'nearestBpbdName': 'BPBD Kota Malang',
      'nearestBpbdPhone': '0341-325985',
      'distanceToBpbdKm': 1.2 + _rng.nextDouble() * 3,
      'generatedAt': DateTime.now().toIso8601String(),
      'isFromCache': false,
      'isMock': true, // flag untuk dev mode
    };
  }

  int _classify(List<double> f) {
    final rain = f[0]; final f2h = f[1];
    final hum = f[2]; final alert = f[5];
    if (alert >= 0.5 || rain > 25 || (rain > 15 && f2h > 15)) return 2;
    if (rain > 10 || f2h > 12 || hum > 0.88) return 1;
    return 0;
  }

  Map<String, String> _getMockMessages(int pred, String point) {
    const msgs = {
      2: {
        'message': '🚨 Hujan sangat deras mengancam. Air berpotensi meluap dalam waktu dekat. Segera pindahkan kendaraan dan naikan barang berharga.',
        'action': '🚨 EVAKUASI SEGERA ke BPBD Kota Malang. Hubungi: 0341-325985.',
      },
      1: {
        'message': '⚠️ Hujan deras terus turun. Waspadai potensi genangan di jalan rendah. Pantau kondisi dan siapkan tas darurat.',
        'action': '⚠️ Hindari jalan rendah. Parkir kendaraan di tempat tinggi. Siagakan tas darurat.',
      },
      0: {
        'message': '✅ Kondisi cuaca aman saat ini. Tidak ada ancaman banjir yang terdeteksi. Tetap pantau PLUVIALERT secara berkala.',
        'action': '✅ Tetap pantau kondisi cuaca. Update otomatis setiap 15 menit.',
      },
    };
    return Map<String, String>.from(msgs[pred] ?? msgs[0]!);
  }

  Future<void> signInAnonymously() async {}
  Future<void> updateUserLocation(double lat, double lon, String? token) async {}
  Future<bool> uploadUserReport(dynamic report) async => true;
  Future<List<dynamic>> getAreaReports(double lat, double lon, double r) async => [];
}
