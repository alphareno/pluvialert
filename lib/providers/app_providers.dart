// lib/providers/app_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../models/user_report.dart';
import '../services/location_service.dart';

// ── Location ──────────────────────────────────────────────────────────────────
final locationServiceProvider = Provider<LocationService>(
    (_) => LocationService());

final currentPositionProvider = FutureProvider<Position?>((ref) async {
  return LocationService().getCurrentPosition();
});

final livePositionProvider = StreamProvider<Position>((ref) {
  // Stream dengan error guard — jika GPS mati tidak crash app
  return LocationService().positionStream().handleError((e) {
    // GPS error diabaikan — app tetap jalan dengan posisi terakhir
  });
});

// ── Connectivity ──────────────────────────────────────────────────────────────
final isOnlineProvider = StateProvider<bool>((_) => true);

// ── App Settings ──────────────────────────────────────────────────────────────
class AppSettings {
  final bool notificationsEnabled;
  final bool geofencingEnabled;
  final bool offlineModeEnabled;
  final double alertRadiusKm;

  const AppSettings({
    this.notificationsEnabled = true,
    this.geofencingEnabled = true,
    this.offlineModeEnabled = true,
    this.alertRadiusKm = 5.0,
  });

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? geofencingEnabled,
    bool? offlineModeEnabled,
    double? alertRadiusKm,
  }) => AppSettings(
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    geofencingEnabled: geofencingEnabled ?? this.geofencingEnabled,
    offlineModeEnabled: offlineModeEnabled ?? this.offlineModeEnabled,
    alertRadiusKm: alertRadiusKm ?? this.alertRadiusKm,
  );
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier() : super(const AppSettings());

  void setNotifications(bool v) => state = state.copyWith(notificationsEnabled: v);
  void setGeofencing(bool v) => state = state.copyWith(geofencingEnabled: v);
  void setOfflineMode(bool v) => state = state.copyWith(offlineModeEnabled: v);
  void setAlertRadius(double r) => state = state.copyWith(alertRadiusKm: r);
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>(
  (_) => AppSettingsNotifier(),
);

// ── User Reports (local state) ─────────────────────────────────────────────────
class UserReportsNotifier extends StateNotifier<List<UserReport>> {
  UserReportsNotifier() : super([]);

  void addReport(UserReport r) => state = [r, ...state];
  void removeReport(String id) => state = state.where((r) => r.id != id).toList();
  void clear() => state = [];
}

final userReportsProvider =
    StateNotifierProvider<UserReportsNotifier, List<UserReport>>(
  (_) => UserReportsNotifier(),
);
