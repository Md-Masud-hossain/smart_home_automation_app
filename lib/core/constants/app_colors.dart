import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF0F172A); // Deep Slate Dark
  static const Color cardBg = Color(0xFF1E293B); // Card Surface
  static const Color primary = Color(
    0xFF38BDF8,
  ); // Electric Blue (Active Switch)
  static const Color accent = Color(0xFF22C55E); // Online Indicator Green
  static const Color textPrimary = Color(0xFFF8FAFC); // White Text
  static const Color textSecondary = Color(0xFF94A3B8); // Muted Grey Text
  static const Color error = Color(0xFFEF4444);

  static Color? get cardBackground => null; // Offline / Error Red
}
