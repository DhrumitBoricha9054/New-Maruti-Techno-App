import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    this.width = double.infinity,
    required this.height,
    this.radius = 8,
    this.color = AppColors.surfaceMuted,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

Widget _shimmerWrap(Widget child, {Color? highlight}) {
  return child
      .animate(onPlay: (controller) => controller.repeat())
      .shimmer(
        duration: 1250.ms,
        color: highlight ?? Colors.white.withValues(alpha: 0.7),
      );
}

/// Shimmer skeleton matching the Home Dashboard hero card, quick metrics, and movements.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _shimmerWrap(
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.darkCard,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SkeletonBox(width: 110, height: 14, color: AppColors.darkCardTrack),
                    Spacer(),
                    _SkeletonBox(
                      width: 66,
                      height: 24,
                      radius: 999,
                      color: AppColors.darkCardTrack,
                    ),
                  ],
                ),
                SizedBox(height: 16),
                _SkeletonBox(width: 160, height: 38, color: AppColors.darkCardTrack),
                SizedBox(height: 18),
                _SkeletonBox(height: 8, radius: 999, color: AppColors.darkCardTrack),
                SizedBox(height: 14),
                _SkeletonBox(width: 220, height: 12, color: AppColors.darkCardTrack),
              ],
            ),
          ),
          highlight: Colors.white.withValues(alpha: 0.14),
        ),
        const SizedBox(height: AppSpacing.md),
        _shimmerWrap(
          Row(
            children: [
              Expanded(
                child: WarehouseCard(
                  padding: const EdgeInsets.all(16),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SkeletonBox(width: 40, height: 40, radius: 12),
                          SizedBox(width: 12),
                          _SkeletonBox(width: 56, height: 28),
                        ],
                      ),
                      SizedBox(height: 14),
                      _SkeletonBox(width: 100, height: 12),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: WarehouseCard(
                  padding: const EdgeInsets.all(16),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SkeletonBox(width: 40, height: 40, radius: 12),
                          SizedBox(width: 12),
                          _SkeletonBox(width: 56, height: 28),
                        ],
                      ),
                      SizedBox(height: 14),
                      _SkeletonBox(width: 110, height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _shimmerWrap(
          WarehouseCard(
            padding: const EdgeInsets.all(16),
            child: const Row(
              children: [
                _SkeletonBox(width: 38, height: 38, radius: 10),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBox(width: 145, height: 15),
                      SizedBox(height: 6),
                      _SkeletonBox(width: 96, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _shimmerWrap(
          WarehouseCard(
            child: const Column(
              children: [
                _MovementRowSkeleton(),
                Divider(height: 24, color: AppColors.divider),
                _MovementRowSkeleton(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MovementRowSkeleton extends StatelessWidget {
  const _MovementRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        _SkeletonBox(width: 44, height: 44, radius: 13),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBox(width: 92, height: 15),
              SizedBox(height: 6),
              _SkeletonBox(width: 128, height: 12),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _SkeletonBox(width: 42, height: 15),
            SizedBox(height: 6),
            _SkeletonBox(width: 72, height: 22, radius: 999),
          ],
        ),
      ],
    );
  }
}

/// Shimmer skeleton list for Inward Receipts, Outward Dispatch, and Item Catalog.
class WarehouseListSkeleton extends StatelessWidget {
  const WarehouseListSkeleton({
    super.key,
    this.itemCount = 3,
    this.showActionButton = true,
    this.showProgressBar = false,
  });

  final int itemCount;
  final bool showActionButton;
  final bool showProgressBar;

  @override
  Widget build(BuildContext context) {
    return _shimmerWrap(
      Column(
        children: List.generate(itemCount, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: WarehouseCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      _SkeletonBox(width: 44, height: 44, radius: 13),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SkeletonBox(width: 150, height: 15),
                            SizedBox(height: 6),
                            _SkeletonBox(width: 96, height: 12),
                          ],
                        ),
                      ),
                      _SkeletonBox(width: 78, height: 24, radius: 999),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    children: [
                      Expanded(child: _SkeletonBox(width: 170, height: 14)),
                      SizedBox(width: 24),
                      _SkeletonBox(width: 64, height: 22),
                    ],
                  ),
                  if (showProgressBar) ...[
                    const SizedBox(height: 12),
                    const _SkeletonBox(height: 8, radius: 999),
                    const SizedBox(height: 8),
                    const _SkeletonBox(width: 90, height: 12),
                  ],
                  if (showActionButton && index == 0) ...[
                    const SizedBox(height: 16),
                    const _SkeletonBox(height: 48, radius: 14),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
