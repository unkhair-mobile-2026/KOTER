import 'package:flutter/material.dart';

/// Palet warna resmi aplikasi Koter sesuai spesifikasi desain Figma
class AppColors {
  AppColors._();

  // Background utama dan surface
  static const Color background = Color(0xFF040814); // Deep Navy / Midnight
  static const Color cardSurface = Color(0xFF081024); // Card Container
  static const Color cardBorder = Color(0xFF1E2D4A); // Card Subtle Border
  static const Color inputBackground = Color(0xFF070D1E); // Input Field Fill
  static const Color inputBorder = Color(0xFF1B2A47); // Input Field Border
  static const Color inputBorderFocus = Color(0xFF0066FF); // Input Focus Border

  // Primary Accent (Vibrant Concert Blue)
  static const Color primary = Color(0xFF0066FF); // Electric Blue Action
  static const Color primaryHover = Color(0xFF1A75FF);
  static const Color primaryDark = Color(0xFF0052CC);

  // Typography Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLink = Color(0xFF0066FF);

  // Social Auth Buttons
  static const Color socialButtonBg = Color(0xFF0A1329);
  static const Color socialButtonBorder = Color(0xFF1C2C4D);

  // Status & Highlights
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color divider = Color(0xFF1E293B);
}
