// lib/config/dev_config.dart
// ─────────────────────────────────────────────────────────────────────────────
// PLUVIALERT Dev Configuration
// Set DEV_MODE = false sebelum build release / presentasi PKM
// ─────────────────────────────────────────────────────────────────────────────

const bool kDevMode = bool.fromEnvironment('DEV_MODE', defaultValue: false);

// Jalankan dengan: flutter run --dart-define=DEV_MODE=true
// Build release:   flutter build apk --release (DEV_MODE=false otomatis)

class DevConfig {
  DevConfig._();

  static const bool isDevMode = kDevMode;

  // Mock scenario untuk testing UI
  // Ganti nilai ini untuk test skenario berbeda saat dev
  static const String mockScenario = 'heavyRain'; // normal|heavyRain|flood|bmkgAlert|offline

  static void printDevBanner() {
    if (isDevMode) {
      // ignore: avoid_print
      print('''
╔══════════════════════════════════════════╗
║   ⚠️  PLUVIALERT DEV MODE AKTIF          ║
║   Mock BMKG + Mock Firebase digunakan   ║
║   Skenario: $mockScenario
║   flutter run --dart-define=DEV_MODE=true║
╚══════════════════════════════════════════╝
''');
    }
  }
}
