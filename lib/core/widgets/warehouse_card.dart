import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';

/// Standard borderless floating pure white card used across the entire app
/// (`radius: 22`, soft multi-layer ambient shadow on `#F6F7F9`).
class WarehouseCard extends StatefulWidget {
  const WarehouseCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
    this.color = AppColors.surface,
    this.onTap,
    this.borderColor,
    this.radius = 22,
    this.boxShadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double radius;
  final List<BoxShadow>? boxShadow;

  @override
  State<WarehouseCard> createState() => _WarehouseCardState();
}

class _WarehouseCardState extends State<WarehouseCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    final container = AnimatedScale(
      scale: (_pressed && motion) ? 0.98 : 1.0,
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
          boxShadow: widget.boxShadow ??
              const [
                BoxShadow(
                  color: Color(0x0D111827),
                  blurRadius: 22,
                  offset: Offset(0, 7),
                ),
                BoxShadow(
                  color: Color(0x05111827),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
        ),
        child: widget.child,
      ),
    );

    if (widget.onTap == null) return container;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: container,
    );
  }
}
