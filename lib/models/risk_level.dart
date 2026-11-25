// lib/models/risk_level.dart
import 'package:flutter/material.dart';

enum RiskLevel {
  safe,
  warning,
  danger;

  // Label Bahasa Indonesia
  String get label {
    switch (this) {
      case RiskLevel.safe:    return 'AMAN';
      case RiskLevel.warning: return 'WASPADA';
      case RiskLevel.danger:  return 'DARURAT';
    }
  }

  String get emoji {
    switch (this) {
      case RiskLevel.safe:    return '\u2705'; // ✅
      case RiskLevel.warning: return '\u26a0\ufe0f'; // ⚠️
      case RiskLevel.danger:  return '\U0001f6a8'; // 🚨
    }
  }

  Color get color {
    switch (this) {
      case RiskLevel.safe:    return const Color(0xFF4CAF50);
      case RiskLevel.warning: return const Color(0xFFFF9800);
      case RiskLevel.danger:  return const Color(0xFFF44336);
    }
  }

  Color get darkColor {
    switch (this) {
      case RiskLevel.safe:    return const Color(0xFF2E7D32);
      case RiskLevel.warning: return const Color(0xFFE65100);
      case RiskLevel.danger:  return const Color(0xFFB71C1C);
    }
  }

  int get priority {
    switch (this) {
      case RiskLevel.safe:    return 0;
      case RiskLevel.warning: return 1;
      case RiskLevel.danger:  return 2;
    }
  }

  // Terima kedua format: safe/warning/danger DAN aman/waspada/darurat
  static RiskLevel fromString(String s) {
    switch (s.toLowerCase().trim()) {
      case 'danger':
      case 'darurat':
      case 'high':
        return RiskLevel.danger;
      case 'warning':
      case 'waspada':
      case 'medium':
        return RiskLevel.warning;
      default:
        return RiskLevel.safe;
    }
  }

  static RiskLevel fromIndex(int i) {
    switch (i) {
      case 2:  return RiskLevel.danger;
      case 1:  return RiskLevel.warning;
      default: return RiskLevel.safe;
    }
  }
}
