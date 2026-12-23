import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    this.width = double.infinity,
    required this.height,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.shimmerBase,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

Widget _shimmerWrap(
  BuildContext context,
  Widget child, {
  Color? highlight,
}) {
  if (!AppMotion.enabled(context)) return child;
  return child
      .animate(onPlay: (controller) => controller.repeat())
      .shimmer(
        duration: 1400.ms,
        color: highlight ?? AppColors.shimmerHighlight,
      );
}

/// Shimmer skeleton matching `08_skeleton.html` (overlapping hero, stat tiles, 7-day bars, movements).
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const barHeights = [
      (60.0, 40.0),
      (40.0, 55.0),
      (70.0, 35.0),
      (30.0, 60.0),
      (55.0, 30.0),
      (45.0, 50.0),
      (75.0, 45.0),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _shimmerWrap(
          context,
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.shimmerBase,
              borderRadius: BorderRadius.circular(AppSpacing.heroCardRadius),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _shimmerWrap(
          context,
          Row(
            children: [
              Expanded(
                child: WarehouseCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SkeletonBox(width: 32, height: 32, radius: 16),
                          SizedBox(width: 8),
                          _SkeletonBox(width: 60, height: 10, radius: 5),
                        ],
                      ),
                      SizedBox(height: 10),
                      _SkeletonBox(width: 56, height: 20, radius: 8),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: WarehouseCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SkeletonBox(width: 32, height: 32, radius: 16),
                          SizedBox(width: 8),
                          _SkeletonBox(width: 60, height: 10, radius: 5),
                        ],
                      ),
                      SizedBox(height: 10),
                      _SkeletonBox(width: 56, height: 20, radius: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _shimmerWrap(
          context,
          WarehouseCard(
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SkeletonBox(width: 96, height: 14, radius: 7),
                    _SkeletonBox(width: 70, height: 20, radius: 10),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 88,
                  child: Row(
                    children: [
                      for (final pair in barHeights)
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _SkeletonBox(
                                width: 8,
                                height: pair.$1,
                                radius: 4,
                              ),
                              const SizedBox(width: 3),
                              _SkeletonBox(
                                width: 8,
                                height: pair.$2,
                                radius: 4,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _shimmerWrap(
          context,
          WarehouseCard(
            child: const Column(
              children: [
                _MovementRowSkeleton(),
                SizedBox(height: 12),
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
        _SkeletonBox(width: 36, height: 36, radius: 18),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBox(width: 96, height: 12, radius: 6),
              SizedBox(height: 6),
              _SkeletonBox(width: 70, height: 10, radius: 5),
            ],
          ),
        ),
        _SkeletonBox(width: 44, height: 14, radius: 7),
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
      context,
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
                      _SkeletonBox(width: 40, height: 40, radius: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SkeletonBox(width: 140, height: 13, radius: 6),
                            SizedBox(height: 6),
                            _SkeletonBox(width: 110, height: 11, radius: 5),
                          ],
                        ),
                      ),
                      _SkeletonBox(width: 72, height: 22, radius: 999),
                    ],
                  ),
                  if (showProgressBar) ...[
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SkeletonBox(width: 84, height: 18, radius: 6),
                        _SkeletonBox(width: 76, height: 11, radius: 5),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const _SkeletonBox(height: 6, radius: 3),
                  ],
                  if (showActionButton && index == 0) ...[
                    const SizedBox(height: 12),
                    const _SkeletonBox(height: 44, radius: 14),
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
