import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';

/// Standard elevated white card container: radius 20, padding 14, shadow 0 1px 8px rgba(22,27,38,.04).
class WarehouseCard extends StatefulWidget {
  const WarehouseCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.surface,
    this.onTap,
    this.borderColor,
    this.radius = AppSpacing.cardRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double radius;

  @override
  State<WarehouseCard> createState() => _WarehouseCardState();
}

class _WarehouseCardState extends State<WarehouseCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    final container = AnimatedScale(
      scale: (_pressed && motion) ? 0.985 : 1.0,
      duration: motion ? const Duration(milliseconds: 140) : Duration.zero,
      curve: Curves.easeOut,
      child: Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(widget.radius),
          border: widget.borderColor != null
              ? Border.all(color: widget.borderColor!)
              : null,
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: widget.child,
      ),
    );

    if (widget.onTap == null) return container;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: container,
    );
  }
}
