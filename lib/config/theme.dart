// lib/config/theme.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  AppTheme._();

  // ─── Brand Colors ───────────────────────────────────────────────────────────
  static const Color primaryDeep = Color(0xFF0A1628);
  static const Color primaryBlue = Color(0xFF1565C0);
  static const Color accentCyan = Color(0xFF00BCD4);

  // ─── Risk Colors ────────────────────────────────────────────────────────────
  static const Color riskSafe = Color(0xFF2E7D32);
  static const Color riskSafeLight = Color(0xFF4CAF50);
  static const Color riskWarning = Color(0xFFE65100);
  static const Color riskWarningLight = Color(0xFFFF9800);
  static const Color riskDanger = Color(0xFFB71C1C);
  static const Color riskDangerLight = Color(0xFFF44336);

  // ─── Neutral ────────────────────────────────────────────────────────────────
  static const Color surfaceDark = Color(0xFF0D1F35);
  static const Color cardDark = Color(0xFF142035);
  static const Color dividerDark = Color(0xFF1E3050);
  static const Color textPrimary = Color(0xFFE8F4FD);
  static const Color textSecondary = Color(0xFF90A4AE);
  static const Color textMuted = Color(0xFF546E7A);

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Poppins',
        colorScheme: const ColorScheme.dark(
          primary: primaryBlue,
          secondary: accentCyan,
          surface: surfaceDark,
          onPrimary: Colors.white,
          onSecondary: primaryDeep,
          onSurface: textPrimary,
        ),
        scaffoldBackgroundColor: primaryDeep,
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryDeep,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: false,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
          ),
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        cardTheme: CardThemeData(
          color: cardDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: dividerDark, width: 1),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: cardDark,
          selectedItemColor: accentCyan,
          unselectedItemColor: textMuted,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          selectedLabelStyle: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
          unselectedLabelStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cardDark,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: dividerDark),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: dividerDark),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: accentCyan, width: 1.5),
          ),
          labelStyle: const TextStyle(color: textSecondary),
          hintStyle: const TextStyle(color: textMuted),
        ),
        dividerColor: dividerDark,
        iconTheme: const IconThemeData(color: textSecondary),
      );
}
