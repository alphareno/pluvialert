// lib/utils/constants.dart
import 'package:google_maps_flutter/google_maps_flutter.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'PLUVIALERT';
  static const String appVersion = '1.0.0-MVP';
  static const String teamName = 'PKM-KC 2026 · Universitas Brawijaya';

  // Hive box names
  static const String hiveWeatherBox  = 'weather_cache';
  static const String hiveReportsBox  = 'pending_reports';
  static const String hiveSettingsBox = 'settings';

  // Cache duration
  static const Duration weatherCacheDuration = Duration(hours: 1);
  static const Duration offlineCacheDuration = Duration(hours: 24);
  static const Duration riskCacheDuration    = Duration(minutes: 30);

  // Geofencing
  static const double geofenceRadius = 5000.0; // meter

  // Malang bounding box
  static const LatLng malangCenter = LatLng(-7.9797, 112.6304);
  static const double malangZoom   = 13.0;
  static const double malangLatMin = -8.0500;
  static const double malangLatMax = -7.9000;
  static const double malangLonMin = 112.5500;
  static const double malangLonMax = 112.7000;

  // Firebase Functions
  static const String functionsRegion  = 'asia-southeast1';
  static const String functionsBaseUrl =
      'https://asia-southeast1-pluvialert-ub.cloudfunctions.net';

  // BMKG API
  static const String bmkgBaseUrl          = 'https://api.bmkg.go.id/publik';
  static const String bmkgWeatherEndpoint  = '/cuaca';
  static const String bmkgWarningEndpoint  = '/peringatan';

  // BPBD Emergency
  static const String bpbdPhone    = '0341-325985';
  static const String emergencyPhone = '112';

  // Risk thresholds (mm/jam)
  static const double thresholdLightRain  = 2.5;
  static const double thresholdModerate   = 10.0;
  static const double thresholdHeavy      = 20.0;
  static const double thresholdVeryHeavy  = 50.0;
}
