// lib/services/cache_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_data.dart';
import '../models/user_report.dart';

class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  static const int _cacheDurationHours = 24;

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ─── Weather Cache ──────────────────────────────────────────────────────────
  Future<void> saveWeather(String key, WeatherData data) async {
    final prefs = await _prefs;
    final payload = {
      'data': data.toJson(),
      'savedAt': DateTime.now().toIso8601String(),
    };
    await prefs.setString('cache_weather_$key', json.encode(payload));
  }

  Future<WeatherData?> loadWeather(String key) async {
    final prefs = await _prefs;
    final raw = prefs.getString('cache_weather_$key');
    if (raw == null) return null;

    try {
      final payload = json.decode(raw);
      final savedAt = DateTime.parse(payload['savedAt']);
      if (DateTime.now().difference(savedAt).inHours > _cacheDurationHours) {
        return null; // Cache expired
      }
      final weatherJson = Map<String, dynamic>.from(payload['data']);
      return WeatherData.fromJson(weatherJson);
    } catch (_) {
      return null;
    }
  }

  // ─── Risk Assessment Cache ──────────────────────────────────────────────────
  Future<void> saveRiskAssessment(String pointId, Map<String, dynamic> data) async {
    final prefs = await _prefs;
    final payload = {
      'data': data,
      'savedAt': DateTime.now().toIso8601String(),
    };
    await prefs.setString('cache_risk_$pointId', json.encode(payload));
  }

  Future<Map<String, dynamic>?> loadRiskAssessment(String pointId) async {
    final prefs = await _prefs;
    final raw = prefs.getString('cache_risk_$pointId');
    if (raw == null) return null;

    try {
      final payload = json.decode(raw);
      final savedAt = DateTime.parse(payload['savedAt']);
      // Risk cache lebih pendek: 1 jam
      if (DateTime.now().difference(savedAt).inHours > 1) return null;
      return Map<String, dynamic>.from(payload['data']);
    } catch (_) {
      return null;
    }
  }

  // ─── User Reports Cache ─────────────────────────────────────────────────────
  Future<void> saveLocalReport(UserReport report) async {
    final prefs = await _prefs;
    final existing = prefs.getStringList('local_reports') ?? [];
    existing.add(json.encode(report.toJson()));
    // Simpan max 50 laporan lokal
    if (existing.length > 50) existing.removeAt(0);
    await prefs.setStringList('local_reports', existing);
  }

  Future<List<UserReport>> loadLocalReports() async {
    final prefs = await _prefs;
    final raw = prefs.getStringList('local_reports') ?? [];
    return raw
        .map((e) => UserReport.fromJson(json.decode(e)))
        .toList()
        .reversed
        .toList();
  }

  // ─── FCM Token ──────────────────────────────────────────────────────────────
  Future<void> saveFcmToken(String token) async {
    final prefs = await _prefs;
    await prefs.setString('fcm_token', token);
  }

  Future<String?> getFcmToken() async {
    final prefs = await _prefs;
    return prefs.getString('fcm_token');
  }

  // ─── User Preferences ───────────────────────────────────────────────────────
  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool('notif_enabled', enabled);
  }

  Future<bool> getNotificationsEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool('notif_enabled') ?? true;
  }

  Future<void> setGeofencingEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool('geofence_enabled', enabled);
  }

  Future<bool> getGeofencingEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool('geofence_enabled') ?? true;
  }

  Future<void> clearExpiredCache() async {
    final prefs = await _prefs;
    final keys = prefs.getKeys().where((k) => k.startsWith('cache_'));
    for (final key in keys) {
      final raw = prefs.getString(key);
      if (raw == null) continue;
      try {
        final payload = json.decode(raw);
        final savedAt = DateTime.parse(payload['savedAt']);
        if (DateTime.now().difference(savedAt).inHours > _cacheDurationHours) {
          await prefs.remove(key);
        }
      } catch (_) {
        await prefs.remove(key);
      }
    }
  }
}
