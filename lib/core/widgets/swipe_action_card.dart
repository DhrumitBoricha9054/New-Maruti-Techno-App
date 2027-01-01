import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';

/// Smooth swipe-left-to-reveal compact Edit & Delete action tray.
class SwipeActionCard extends StatefulWidget {
  const SwipeActionCard({
    super.key,
    required this.child,
    this.onEdit,
    this.onDelete,
    this.enabled = true,
    this.radius = 22,
  });

  final Widget child;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool enabled;
  final double radius;

  @override
  State<SwipeActionCard> createState() => _SwipeActionCardState();
}

class _SwipeActionCardState extends State<SwipeActionCard> {
  double _dragOffset = 0;
  bool _isDragging = false;

  double get _actionWidth {
    var count = 0;
    if (widget.onEdit != null) count++;
    if (widget.onDelete != null) count++;
    return count == 0 ? 0 : (count * 52.0) + ((count - 1) * 6.0) + 12.0;
  }

  void _close() {
    if (_dragOffset != 0 || _isDragging) {
      setState(() {
        _isDragging = false;
        _dragOffset = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxReveal = _actionWidth;
    if (!widget.enabled || maxReveal <= 0) {
      return widget.child;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          Positioned.fill(
            child: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(widget.radius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.onEdit != null)
                    _SwipeActionTile(
                      label: 'Edit',
                      icon: LucideGlyph.slidersHorizontal,
                      bgColor: const Color(0xFFFFF1E6),
                      fgColor: AppColors.accentOrange,
                      onTap: () {
                        _close();
                        widget.onEdit!();
                      },
                    ),
                  if (widget.onEdit != null && widget.onDelete != null)
                    const SizedBox(width: 6),
                  if (widget.onDelete != null)
                    _SwipeActionTile(
                      label: 'Delete',
                      icon: LucideGlyph.x,
                      bgColor: AppColors.criticalTint,
                      fgColor: AppColors.critical,
                      onTap: () {
                        _close();
                        widget.onDelete!();
                      },
                    ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onHorizontalDragStart: (_) {
              setState(() => _isDragging = true);
            },
            onHorizontalDragUpdate: (details) {
              setState(() {
                _dragOffset = (_dragOffset + details.delta.dx)
                    .clamp(-maxReveal, 0.0);
              });
            },
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              setState(() {
                _isDragging = false;
                if (velocity < -220 || _dragOffset < -maxReveal * 0.4) {
                  _dragOffset = -maxReveal;
                } else {
                  _dragOffset = 0;
                }
              });
            },
            onHorizontalDragCancel: () => _close(),
            onTap: _dragOffset != 0 ? _close : null,
            child: AnimatedContainer(
              duration: _isDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(_dragOffset, 0, 0),
              child: AbsorbPointer(
                absorbing: _dragOffset != 0,
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeActionTile extends StatelessWidget {
  const _SwipeActionTile({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  final String label;
  final LucideGlyph icon;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: fgColor.withValues(alpha: 0.22)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppLucideIcon(icon, size: 15, color: fgColor),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.badge.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
