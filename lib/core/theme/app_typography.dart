import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';

/// Plus Jakarta Sans typography scale with tabular numerals matching the redesign spec.
abstract final class AppTypography {
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static TextStyle get stockValueHero => GoogleFonts.plusJakartaSans(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.56,
        color: Colors.white,
        height: 1.3,
        fontFeatures: _tabular,
      );

  static TextStyle get screenTitle => GoogleFonts.plusJakartaSans(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.44,
        color: Colors.white,
        height: 1.35,
        fontFeatures: _tabular,
      );

  static TextStyle get authHeroTitle => GoogleFonts.plusJakartaSans(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.48,
        color: Colors.white,
        height: 1.35,
        fontFeatures: _tabular,
      );

  static TextStyle get statValue => GoogleFonts.plusJakartaSans(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: AppColors.textPrimary,
        height: 1.35,
        fontFeatures: _tabular,
      );

  static TextStyle get stockOnHand => GoogleFonts.plusJakartaSans(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.19,
        color: AppColors.textPrimary,
        height: 1.35,
        fontFeatures: _tabular,
      );

  static TextStyle get cardQuantity => GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.35,
        fontFeatures: _tabular,
      );

  static TextStyle get sectionTitle => GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get cardTitle => GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get body => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get bodyMuted => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get meta => GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get recordId => GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get appBarSubtitle => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.lightTextOnDark,
        height: 1.4,
        fontFeatures: _tabular,
      );

  static TextStyle get badge => GoogleFonts.plusJakartaSans(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        height: 1.1,
        fontFeatures: _tabular,
      );

  static TextStyle get filterTab => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.2,
        fontFeatures: _tabular,
      );

  static TextStyle get button => GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFeatures: _tabular,
      );

  static TextStyle get loginButton => GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        fontFeatures: _tabular,
      );

  static TextStyle get fieldLabel => GoogleFonts.plusJakartaSans(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        fontFeatures: _tabular,
      );

  static TextStyle get searchInput => GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        fontFeatures: _tabular,
      );

  static TextStyle get loginInput => GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        fontFeatures: _tabular,
      );

  static TextStyle get platingProcess => GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 4.4,
        color: AppColors.splashSubtext,
        height: 1.35,
      );
}
