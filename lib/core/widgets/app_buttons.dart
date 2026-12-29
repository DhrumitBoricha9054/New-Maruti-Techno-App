import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

/// Primary action button using the 135° orange gradient (#E8590F -> #C2410C)
/// with 48px default height (44px inside cards) and 0.98 press scale.
class PrimaryActionButton extends StatefulWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.animIcon,
    this.isLoading = false,
    this.expanded = true,
    this.height = AppSpacing.minTouchTarget,
    this.borderRadius = AppSpacing.innerRadius,
    this.trailingIcon,
    this.textStyle,
    this.shadowColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final LucideGlyph? icon;
  final UseAnimType? animIcon;
  final bool isLoading;
  final bool expanded;
  final double height;
  final double borderRadius;
  final LucideGlyph? trailingIcon;
  final TextStyle? textStyle;
  final Color? shadowColor;

  @override
  State<PrimaryActionButton> createState() => _PrimaryActionButtonState();
}

class _PrimaryActionButtonState extends State<PrimaryActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final motion = AppMotion.enabled(context);

    final button = GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.98 : 1.0,
        duration: motion ? const Duration(milliseconds: 150) : Duration.zero,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: enabled ? 1.0 : 0.55,
          duration: motion ? const Duration(milliseconds: 180) : Duration.zero,
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              gradient: AppColors.orangeButtonGradient,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: widget.shadowColor ??
                            AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.isLoading)
                  const UseAnimationIcon(
                    type: UseAnimType.loading2,
                    size: 20,
                    color: Colors.white,
                    repeat: true,
                  )
                else ...[
                  if (widget.animIcon != null) ...[
                    UseAnimationIcon(
                      type: widget.animIcon!,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                  ] else if (widget.icon != null) ...[
                    AppLucideIcon(widget.icon!, size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (widget.textStyle ?? AppTypography.button)
                          .copyWith(color: Colors.white),
                    ),
                  ),
                  if (widget.trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    AppLucideIcon(
                      widget.trailingIcon!,
                      size: 18,
                      color: Colors.white,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return widget.expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Soft peach secondary action button (#FFEDE3 bg, #C2410C text/icons).
class SecondaryActionButton extends StatefulWidget {
  const SecondaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.animIcon,
    this.expanded = true,
    this.height = AppSpacing.minTouchTarget,
    this.borderRadius = AppSpacing.innerRadius,
  });

  final String label;
  final VoidCallback? onPressed;
  final LucideGlyph? icon;
  final UseAnimType? animIcon;
  final bool expanded;
  final double height;
  final double borderRadius;

  @override
  State<SecondaryActionButton> createState() => _SecondaryActionButtonState();
}

class _SecondaryActionButtonState extends State<SecondaryActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final motion = AppMotion.enabled(context);

    final button = GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.98 : 1.0,
        duration: motion ? const Duration(milliseconds: 150) : Duration.zero,
        curve: Curves.easeOut,
        child: Container(
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
          child: Row(
            mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.animIcon != null) ...[
                UseAnimationIcon(
                  type: widget.animIcon!,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
              ] else if (widget.icon != null) ...[
                AppLucideIcon(widget.icon!, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.button.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return widget.expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
