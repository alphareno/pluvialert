// lib/services/firebase_service.dart
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../config/app_config.dart';
import '../config/dev_config.dart';
import '../models/user_report.dart';
import '../models/weather_data.dart';
import 'cache_service.dart';
import 'mock_firebase_service.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final _logger = Logger();
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  // Cloud Function base URL (ganti dengan project ID asli)
  static const String _functionsBase =
      'https://asia-southeast1-pluvialert-ub.cloudfunctions.net';

  // ─── Anonymous Auth ─────────────────────────────────────────────────────────
  Future<void> signInAnonymously() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
      _logger.d('Signed in: ${_auth.currentUser?.uid}');
    }
  }

  // ─── Assess Risk via Cloud Function ────────────────────────────────────────
  Future<Map<String, dynamic>?> assessRisk({
    required double lat, required double lon,
    required WeatherData weather,
    required String floodPointId, required String floodPointName,
    required int historicalFloodCount,
    required double maxWaterLevelCm,
    required double drainageCapacityM3s,
  }) async {
    // Dev mode: pakai mock tanpa network
    if (DevConfig.isDevMode) {
      return MockFirebaseService().assessRisk(
        lat: lat, lon: lon, weather: weather,
        floodPointId: floodPointId, floodPointName: floodPointName,
        historicalFloodCount: historicalFloodCount,
        maxWaterLevelCm: maxWaterLevelCm,
        drainageCapacityM3s: drainageCapacityM3s,
      );
    }

    // Cek cache dulu (cache 1 jam)
    final cached = await CacheService().loadRiskAssessment(floodPointId);
    if (cached != null) {
      _logger.d('Risk dari cache: $floodPointId');
      return {...cached, 'isFromCache': true};
    }

    try {
      final url = Uri.parse('$_functionsBase/assessRisk');
      final body = json.encode({
        'lat': lat, 'lon': lon,
        'floodPointId': floodPointId,
        'floodPointName': floodPointName,
        'historicalFloodCount': historicalFloodCount,
        'maxWaterLevelCm': maxWaterLevelCm,
        'drainageCapacityM3s': drainageCapacityM3s,
        'weather': weather.toJson(),
      });

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final result = json.decode(response.body) as Map<String, dynamic>;
        await CacheService().saveRiskAssessment(floodPointId, result);
        return result;
      }
      _logger.e('Cloud Function ${response.statusCode}: ${response.body}');
      return null;
    } catch (e) {
      _logger.e('assessRisk network error: $e');
      return null;
    }
  }

  // ─── Upload User Report ─────────────────────────────────────────────────────
  Future<bool> uploadUserReport(UserReport report) async {
    if (DevConfig.isDevMode) return true; // Mock success
    try {
      await _db.collection('user_reports').doc(report.id).set({
        ...report.toJson(),
        'userId': _userId ?? 'anonymous',
        'serverTimestamp': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      _logger.e('Upload report failed: $e');
      await CacheService().saveLocalReport(report);
      return false;
    }
  }

  // ─── Update Lokasi User ─────────────────────────────────────────────────────
  Future<void> updateUserLocation(double lat, double lon, String? fcmToken) async {
    if (_userId == null || DevConfig.isDevMode) return;
    try {
      await _db.collection('user_locations').doc(_userId).set({
        'lat': lat, 'lon': lon,
        'fcmToken': fcmToken,
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
      }, SetOptions(merge: true));
    } catch (e) {
      _logger.w('Update location failed: $e');
    }
  }

  // ─── Laporan Warga di Area ──────────────────────────────────────────────────
  Future<List<UserReport>> getAreaReports(
      double lat, double lon, double radiusKm) async {
    if (DevConfig.isDevMode) return [];
    try {
      final snap = await _db.collection('user_reports')
          .where('isVerified', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snap.docs
          .map((d) => UserReport.fromJson(d.data()))
          .where((r) {
            final d = _haversineM(lat, lon, r.lat, r.lon);
            return d <= radiusKm * 1000;
          })
          .toList();
    } catch (e) {
      _logger.e('getAreaReports: $e');
      return [];
    }
  }

  double _haversineM(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000.0;
    final dLat = (lat2 - lat1) * 3.14159 / 180;
    final dLon = (lon2 - lon1) * 3.14159 / 180;
    final a = dLat * dLat / 4 + dLon * dLon / 4;
    return R * 2 * (a < 1 ? a : 1);
  }
}
