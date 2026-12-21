import 'package:flutter/material.dart';

/// Warehouse Redesign color palette aligned with the Splash, Login, and Dashboard screens.
abstract final class AppColors {
  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF5F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFECEFF4);
  static const Color darkCard = Color(0xFF141926);
  static const Color darkCardTrack = Color(0xFF2D3548);

  // Brand Accents
  static const Color accentOrange = Color(0xFFF97316);
  static const Color primary = Color(0xFFC2410C);
  static const Color primaryPressed = Color(0xFF9A3412);
  static const Color primaryTint = Color(0xFFFFEDE5);

  // Semantic Status Colors
  static const Color success = Color(0xFF0E9F6E);
  static const Color successTint = Color(0xFFE6F7F0);

  static const Color warning = Color(0xFFD98806);
  static const Color warningTint = Color(0xFFFEF6E6);

  static const Color critical = Color(0xFFDC2626);
  static const Color criticalTint = Color(0xFFFEECEB);

  static const Color info = Color(0xFF2563EB);
  static const Color infoTint = Color(0xFFEAF1FE);

  // Chart / Breakdown Segments
  static const Color segmentDrivers = Color(0xFFF97316);
  static const Color segmentTrack = Color(0xFFFDBA8C);
  static const Color segmentDownlights = Color(0xFF93C5FD);

  // Text & Borders
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF1F3F6);
}
