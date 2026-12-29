import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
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

/// Shimmer skeleton matching the redesigned warm editorial Home dashboard:
/// stock balance hero, 5 circular quick actions, 2×2 white metric cards,
/// segmented Employees Today gauge, and Daily Activities chart card.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const barHeights = [44.0, 62.0, 38.0, 74.0, 52.0, 68.0];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero stock balance skeleton
        _shimmerWrap(
          context,
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBox(width: 152, height: 12, radius: 6),
              SizedBox(height: 10),
              Row(
                children: [
                  _SkeletonBox(width: 148, height: 32, radius: 10),
                  SizedBox(width: 10),
                  _SkeletonBox(width: 82, height: 26, radius: 999),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  _SkeletonBox(width: 78, height: 26, radius: 999),
                  SizedBox(width: 8),
                  _SkeletonBox(width: 92, height: 26, radius: 999),
                  SizedBox(width: 8),
                  _SkeletonBox(width: 82, height: 26, radius: 999),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Quick action circles row
        _shimmerWrap(
          context,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              5,
              (_) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SkeletonBox(width: 50, height: 50, radius: 25),
                  SizedBox(height: 7),
                  _SkeletonBox(width: 42, height: 10, radius: 5),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Section title
        _shimmerWrap(
          context,
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SkeletonBox(width: 118, height: 15, radius: 7),
              _SkeletonBox(width: 60, height: 11, radius: 6),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2×2 Quick Overview pure white borderless metric card skeletons
        _shimmerWrap(
          context,
          const Column(
            children: [
              Row(
                children: [
                  Expanded(child: _QuickOverviewTileSkeleton(isRing: true)),
                  SizedBox(width: 12),
                  Expanded(child: _QuickOverviewTileSkeleton(isRing: true)),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _QuickOverviewTileSkeleton(isRing: false)),
                  SizedBox(width: 12),
                  Expanded(child: _QuickOverviewTileSkeleton(isRing: false)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Segmented Employees Today gauge card skeleton
        _shimmerWrap(
          context,
          WarehouseCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SkeletonBox(width: 128, height: 15, radius: 7),
                    Spacer(),
                    _SkeletonBox(width: 18, height: 18, radius: 9),
                  ],
                ),
                SizedBox(height: 6),
                _SkeletonBox(width: 72, height: 10, radius: 5),
                SizedBox(height: 16),
                Row(
                  children: [
                    _SkeletonBox(width: 124, height: 68, radius: 34),
                    SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              _SkeletonBox(width: 7, height: 7, radius: 4),
                              SizedBox(width: 8),
                              _SkeletonBox(width: 56, height: 11, radius: 5),
                              Spacer(),
                              _SkeletonBox(width: 24, height: 13, radius: 6),
                            ],
                          ),
                          SizedBox(height: 16),
                          Row(
                            children: [
                              _SkeletonBox(width: 7, height: 7, radius: 4),
                              SizedBox(width: 8),
                              _SkeletonBox(width: 48, height: 11, radius: 5),
                              Spacer(),
                              _SkeletonBox(width: 20, height: 13, radius: 6),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Daily Activities chart card skeleton
        _shimmerWrap(
          context,
          WarehouseCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SkeletonBox(width: 112, height: 15, radius: 7),
                    _SkeletonBox(width: 68, height: 22, radius: 999),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 92,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final h in barHeights)
                        Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _SkeletonBox(width: 16, height: h, radius: 8),
                            const SizedBox(height: 8),
                            const _SkeletonBox(width: 28, height: 9, radius: 5),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const _SkeletonBox(width: double.infinity, height: 1, radius: 1),
                const SizedBox(height: 10),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SkeletonBox(width: 84, height: 11, radius: 5),
                    _SkeletonBox(width: 72, height: 12, radius: 6),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickOverviewTileSkeleton extends StatelessWidget {
  const _QuickOverviewTileSkeleton({required this.isRing});

  final bool isRing;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _SkeletonBox(width: 28, height: 28, radius: 9),
              SizedBox(width: 8),
              _SkeletonBox(width: 62, height: 12, radius: 6),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SkeletonBox(width: 44, height: 22, radius: 7),
                    SizedBox(height: 6),
                    _SkeletonBox(width: 52, height: 10, radius: 5),
                  ],
                ),
              ),
              if (isRing)
                const _SkeletonBox(width: 44, height: 44, radius: 22)
              else
                const _SkeletonBox(width: 50, height: 34, radius: 10),
            ],
          ),
        ],
      ),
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
