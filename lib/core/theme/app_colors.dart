import 'package:flutter/material.dart';

/// Warehouse Redesign color palette matching the NMT design specification.
abstract final class AppColors {
  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF6F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F3F6);
  static const Color border = Color(0xFFEAECEF);
  static const Color divider = Color(0xFFF1F3F6);

  // Brand Orange & Gradients (Rich Burnt-Tangerine)
  static const Color accentOrange = Color(0xFFEA580C);
  static const Color buttonGradientStart = Color(0xFFFB7B1E);
  static const Color buttonGradientEnd = Color(0xFFC2410C);
  static const Color primary = Color(0xFFC2410C);
  static const Color primaryPressed = Color(0xFF9A3412);
  static const Color primaryTint = Color(0xFFFFF1E6);
  static const Color todayChartTint = Color(0xFFFFF5EC);
  static const Color lightOrange = Color(0xFFFDBA74);
  static const Color orangeOnDark = Color(0xFFFB923C);
  static const Color heroLabelTint = Color(0xFFFFEAD8);

  // Dark Screens & Curved App Bar
  static const Color darkBase = Color(0xFF131418);
  static const Color darkGlow = Color(0xFF3B2015);
  static const Color darkAppBarStart = Color(0xFF4A2414);
  static const Color darkCard = Color(0xFF161B26);
  static const Color darkCardTrack = Color(0xFF2D3548);
  static const Color logoDisc = Color(0xFF1E1F25);

  // Text
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);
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

  // Rich Burnt-Tangerine Orange & Clean White Home Palette
  static const Color homeCanvas = Color(0xFFF6F7F9);
  static const Color homeCard = Color(0xFFFFFFFF);
  static const Color homeSoftSurface = Color(0xFFF2F4F7);
  static const Color homeBorder = Color(0xFFEAECEF);
  static const Color homeInk = Color(0xFF111827);
  static const Color homeMuted = Color(0xFF64748B);
  static const Color homeOrange = Color(0xFFEA580C);
  static const Color homeOrangeBright = Color(0xFFFB7B1E);
  static const Color homeOrangeStrong = Color(0xFFC2410C);
  static const Color homeOrangeTint = Color(0xFFFFF1E6);
  static const Color homeOrangeSoft = Color(0xFFFED7AA);
  static const Color homeOrangeBarMuted = Color(0xFFFAC7A0);
  static const Color homeHeroStart = Color(0xFFFB7B1E);
  static const Color homeHeroMid = Color(0xFFEA580C);
  static const Color homeHeroEnd = Color(0xFFC2410C);
  static const Color homeHeroInk = Color(0xFFFFFFFF);
  static const Color homeHeroMuted = Color(0xFFFFEAD8);
  static const Color homeAnalyticsBg = Color(0xFFFFFBF8);

  static const LinearGradient homeHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.55, 1.0],
    colors: [homeHeroStart, homeHeroMid, homeHeroEnd],
  );

  static const LinearGradient homeOrangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [homeOrangeBright, homeOrange],
  );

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
