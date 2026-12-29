import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

/// Sculptural full-pill primary action button using our rich burnt-tangerine
/// orange gradient with a soft warm glow halo and optional frosted circular icon disc.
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
    this.borderRadius = 999,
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
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.965 : 1.0,
        duration: motion ? const Duration(milliseconds: 140) : Duration.zero,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: enabled ? 1.0 : 0.55,
          duration: motion ? const Duration(milliseconds: 180) : Duration.zero,
          child: Container(
            height: widget.height,
            padding: EdgeInsets.only(
              left: (widget.icon != null || widget.animIcon != null) ? 8 : 20,
              right: widget.trailingIcon != null ? 16 : 20,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFF8C3A),
                  Color(0xFFEA580C),
                  Color(0xFFC2410C),
                ],
                stops: [0.0, 0.56, 1.0],
              ),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1.2,
              ),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: widget.shadowColor ??
                            AppColors.accentOrange.withValues(alpha: 0.30),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize:
                  widget.expanded ? MainAxisSize.max : MainAxisSize.min,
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
                  if (widget.animIcon != null || widget.icon != null) ...[
                    Container(
                      width: (widget.height - 14).clamp(26.0, 34.0),
                      height: (widget.height - 14).clamp(26.0, 34.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: widget.animIcon != null
                          ? UseAnimationIcon(
                              type: widget.animIcon!,
                              size: 16,
                              color: Colors.white,
                            )
                          : AppLucideIcon(
                              widget.icon!,
                              size: 16,
                              strokeWidth: 2.0,
                              color: Colors.white,
                            ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (widget.textStyle ?? AppTypography.button)
                          .copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    AppLucideIcon(
                      widget.trailingIcon!,
                      size: 18,
                      strokeWidth: 2.0,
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

    return widget.expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}

/// Sculptural soft floating white pill button matching the tactile reference
/// (`Back` / `Next` / `Send` / `Submit`). When an icon is provided, it sits
/// inside a softly glowing tinted circular badge in our brand orange.
class SecondaryActionButton extends StatefulWidget {
  const SecondaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.animIcon,
    this.expanded = true,
    this.height = AppSpacing.minTouchTarget,
    this.borderRadius = 999,
    this.tintColor,
    this.accentColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final LucideGlyph? icon;
  final UseAnimType? animIcon;
  final bool expanded;
  final double height;
  final double borderRadius;
  final Color? tintColor;
  final Color? accentColor;

  @override
  State<SecondaryActionButton> createState() => _SecondaryActionButtonState();
}

class _SecondaryActionButtonState extends State<SecondaryActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final motion = AppMotion.enabled(context);
    final accent = widget.accentColor ?? AppColors.accentOrange;
    final tint = widget.tintColor ?? AppColors.primaryTint;
    final hasIcon = widget.icon != null || widget.animIcon != null;

    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.965 : 1.0,
        duration: motion ? const Duration(milliseconds: 140) : Duration.zero,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: enabled ? 1.0 : 0.55,
          duration: motion ? const Duration(milliseconds: 160) : Duration.zero,
          child: Container(
            height: widget.height,
            padding: EdgeInsets.only(
              left: hasIcon ? 7 : 20,
              right: 20,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFFFFF), Color(0xFFF6F7F9)],
              ),
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: Colors.white,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: hasIcon
                      ? accent.withValues(alpha: 0.14)
                      : AppColors.textPrimary.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize:
                  widget.expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasIcon) ...[
                  Container(
                    width: (widget.height - 14).clamp(26.0, 34.0),
                    height: (widget.height - 14).clamp(26.0, 34.0),
                    decoration: BoxDecoration(
                      color: tint,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.24),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: widget.animIcon != null
                        ? UseAnimationIcon(
                            type: widget.animIcon!,
                            size: 16,
                            color: accent,
                          )
                        : AppLucideIcon(
                            widget.icon!,
                            size: 16,
                            strokeWidth: 2.0,
                            color: accent,
                          ),
                  ),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.button.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return widget.expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}

/// Tactile sculptural floating circular icon button (matching the Phone/Email/
/// Address/Web row in the button reference).
class PremiumCircleIconButton extends StatefulWidget {
  const PremiumCircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.label,
    this.size = 48,
    this.iconColor = AppColors.textPrimary,
    this.backgroundColor,
    this.tooltip,
  });

  final LucideGlyph icon;
  final VoidCallback? onPressed;
  final String? label;
  final double size;
  final Color iconColor;
  final Color? backgroundColor;
  final String? tooltip;

  @override
  State<PremiumCircleIconButton> createState() =>
      _PremiumCircleIconButtonState();
}

class _PremiumCircleIconButtonState extends State<PremiumCircleIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final motion = AppMotion.enabled(context);

    Widget circle = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.92 : 1.0,
        duration: motion ? const Duration(milliseconds: 120) : Duration.zero,
        curve: Curves.easeOut,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.backgroundColor,
            gradient: widget.backgroundColor == null
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFFFFF), Color(0xFFF5F6F8)],
                  )
                : null,
            border: Border.all(color: Colors.white, width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14111827),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
              BoxShadow(
                color: Color(0x06111827),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: AppLucideIcon(
            widget.icon,
            size: (widget.size * 0.42).clamp(16.0, 22.0),
            strokeWidth: 1.8,
            color: enabled ? widget.iconColor : AppColors.textTertiary,
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      circle = Tooltip(message: widget.tooltip!, child: circle);
    }

    if (widget.label == null) return circle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        circle,
        const SizedBox(height: 6),
        Text(
          widget.label!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.meta.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
