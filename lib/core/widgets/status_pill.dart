import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

enum StatusTone { success, warning, critical, info }

/// Animated status badge pill matching the design system pills (`Received`, `Pending QC`, etc.).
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
  final IconData? icon;
  final UseAnimType? animType;

  @override
  Widget build(BuildContext context) {
    final (bgColor, fgColor) = switch (tone) {
      StatusTone.success => (AppColors.successTint, AppColors.success),
      StatusTone.warning => (AppColors.warningTint, AppColors.warning),
      StatusTone.critical => (AppColors.criticalTint, AppColors.critical),
      StatusTone.info => (AppColors.infoTint, AppColors.info),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: Container(
        key: ValueKey('$label-${tone.name}'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
              ),
              const SizedBox(width: 5),
            ] else if (icon != null) ...[
              Icon(icon, size: 13, color: fgColor),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
