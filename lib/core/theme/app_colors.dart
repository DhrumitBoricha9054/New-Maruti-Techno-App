import 'package:flutter/material.dart';

/// Warehouse Redesign color palette matching the NMT design specification.
abstract final class AppColors {
  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF4F5F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFECEEF2);
  static const Color border = Color(0xFFE7E9ED);
  static const Color divider = Color(0xFFECEEF2);

  // Brand Orange & Gradients
  static const Color accentOrange = Color(0xFFF46A21);
  static const Color buttonGradientStart = Color(0xFFE8590F);
  static const Color buttonGradientEnd = Color(0xFFC2410C);
  static const Color primary = Color(0xFFC2410C);
  static const Color primaryPressed = Color(0xFF9A3412);
  static const Color primaryTint = Color(0xFFFFEDE3);
  static const Color todayChartTint = Color(0xFFFFF3EB);
  static const Color lightOrange = Color(0xFFFFB98F);
  static const Color orangeOnDark = Color(0xFFFB7A33);
  static const Color heroLabelTint = Color(0xFFFFE9DC);

  // Dark Screens & Curved App Bar
  static const Color darkBase = Color(0xFF131418);
  static const Color darkGlow = Color(0xFF3B2015);
  static const Color darkAppBarStart = Color(0xFF4A2414);
  static const Color darkCard = Color(0xFF161B26);
  static const Color darkCardTrack = Color(0xFF2D3548);
  static const Color logoDisc = Color(0xFF1E1F25);

  // Text
  static const Color textPrimary = Color(0xFF161B26);
  static const Color textSecondary = Color(0xFF5F6878);
  static const Color textTertiary = Color(0xFF6B7280);
  static const Color mutedOnDark = Color(0xFF8A8F9C);
  static const Color lightTextOnDark = Color(0xFFC9CED8);
  static const Color splashSubtext = Color(0xFFC3C9D5);

  // Semantic Status Colors (text on tinted background)
  static const Color success = Color(0xFF0B6B45);
  static const Color successTint = Color(0xFFE3F5EC);

  static const Color warning = Color(0xFF855305);
  static const Color warningTint = Color(0xFFFFF1D6);
  static const Color lowStockCardBg = Color(0xFFFFF6E5);

  static const Color critical = Color(0xFFB42318);
  static const Color criticalTint = Color(0xFFFDE8E8);

  static const Color info = Color(0xFF22579A);
  static const Color infoTint = Color(0xFFE6EFFB);

  static const Color neutral = Color(0xFF5F6878);
  static const Color neutralTint = Color(0xFFECEEF2);

  // Stock Progress Bars
  static const Color stockCritical = Color(0xFFD92D20);
  static const Color stockLow = Color(0xFFE08A00);
  static const Color stockHealthy = Color(0xFF12996A);

  // Chart / Breakdown Segments
  static const Color chartInward = Color(0xFFF46A21);
  static const Color chartOutward = Color(0xFF161B26);
  static const Color segmentDrivers = Color(0xFFF46A21);
  static const Color segmentTrack = Color(0xFFFFB98F);
  static const Color segmentDownlights = Color(0xFF22579A);

  // Skeleton Shimmer
  static const Color shimmerBase = Color(0xFFE9ECF1);
  static const Color shimmerHighlight = Color(0xFFF6F7FA);

  // Gradients
  static const LinearGradient orangeButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [buttonGradientStart, buttonGradientEnd],
  );

  static const LinearGradient appBarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.68],
    colors: [darkAppBarStart, darkCard],
  );

  static const RadialGradient darkScreenGradient = RadialGradient(
    center: Alignment.topLeft,
    radius: 1.35,
    stops: [0.0, 0.62],
    colors: [darkGlow, darkBase],
  );
}
