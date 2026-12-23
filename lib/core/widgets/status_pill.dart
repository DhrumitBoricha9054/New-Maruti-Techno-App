import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

enum StatusTone { success, warning, critical, info, neutral }

/// Pill status badge (padding 4 x 9, 10.5/600) matching the redesign status palette.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.animType,
  });

  final String label;
  final StatusTone tone;
  final LucideGlyph? icon;
  final UseAnimType? animType;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);
    final (bgColor, fgColor) = switch (tone) {
      StatusTone.success => (AppColors.successTint, AppColors.success),
      StatusTone.warning => (AppColors.warningTint, AppColors.warning),
      StatusTone.critical => (AppColors.criticalTint, AppColors.critical),
      StatusTone.info => (AppColors.infoTint, AppColors.info),
      StatusTone.neutral => (AppColors.neutralTint, AppColors.neutral),
    };

    return AnimatedSwitcher(
      duration: motion ? const Duration(milliseconds: 260) : Duration.zero,
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: Container(
        key: ValueKey('$label-${tone.name}'),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (animType != null) ...[
              UseAnimationIcon(
                type: animType!,
                size: 14,
                color: fgColor,
                triggerKey: label,
                animate: motion,
              ),
              const SizedBox(width: 4),
            ] else if (icon != null) ...[
              AppLucideIcon(icon!, size: 14, color: fgColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: AppTypography.badge.copyWith(color: fgColor),
            ),
          ],
        ),
      ),
    );
  }
}
