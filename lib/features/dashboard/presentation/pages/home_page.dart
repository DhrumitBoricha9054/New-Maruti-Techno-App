import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.session,
    required this.soundService,
    required this.onNavigateTab,
    required this.onOpenLowStock,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenLowStock;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context.read<DashboardBloc>().add(const DashboardLoaded());
            },
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                118,
              ),
              children: [
                _HeaderRow(
                  session: session,
                  soundService: soundService,
                  onNavigateTab: onNavigateTab,
                  onOpenLowStock: onOpenLowStock,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (state.status == DashboardStatus.loading &&
                    state.summary == null)
                  const DashboardSkeleton()
                else if (state.status == DashboardStatus.failure &&
                    state.summary == null)
                WarehouseErrorCard(
                  onRetry: () =>
                      context.read<DashboardBloc>().add(const DashboardLoaded()),
                )
              else if (state.summary != null) ...[
                _StockHeroCard(summary: state.summary!)
                    .animate()
                    .fadeIn(duration: 360.ms)
                    .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTileCard(
                        value: state.summary!.inwardUnits,
                        subtitle: 'Inward, ${state.summary!.inwardDocks} docks',
                        iconBg: AppColors.successTint,
                        iconColor: AppColors.success,
                        animType: UseAnimType.arrowDown,
                        onTap: () => onNavigateTab(1),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _MetricTileCard(
                        value: state.summary!.outwardUnits,
                        subtitle:
                            'Outward, ${state.summary!.outwardOrdersCount} orders',
                        iconBg: AppColors.infoTint,
                        iconColor: AppColors.info,
                        animType: UseAnimType.truck,
                        onTap: () => onNavigateTab(2),
                      ),
                    ),
                  ],
                )
                    .animate()
                    .fadeIn(delay: 90.ms, duration: 360.ms)
                    .slideY(begin: 0.05, end: 0),
                const SizedBox(height: AppSpacing.md),
                _LowStockBanner(
                  count: state.summary!.lowStockSkuCount,
                  onTap: onOpenLowStock,
                )
                    .animate()
                    .fadeIn(delay: 150.ms, duration: 360.ms)
                    .slideY(begin: 0.05, end: 0),
                const SizedBox(height: AppSpacing.xl),
                Text('Recent movements', style: AppTypography.sectionTitle),
                const SizedBox(height: AppSpacing.md),
                _RecentMovementsCard(
                  movements: state.summary!.recentMovements,
                  onTapItem: (m) => onNavigateTab(
                    m.direction == MovementDirection.inward ? 1 : 2,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 210.ms, duration: 360.ms)
                    .slideY(begin: 0.05, end: 0),
              ],
            ],
          ),
          ),
        );
      },
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.session,
    required this.soundService,
    required this.onNavigateTab,
    required this.onOpenLowStock,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenLowStock;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _showOperatorSheet(context),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              session.initials,
              style: AppTypography.cardTitle.copyWith(color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hi, ${session.firstName}', style: AppTypography.screenTitle),
              const SizedBox(height: 2),
              Text('${session.hubName}, Dec 20', style: AppTypography.meta),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => _showTopNotificationsPanel(context),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const UseAnimationIcon(
                  type: UseAnimType.notification,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.critical,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showOperatorSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          session.initials,
                          style: AppTypography.sectionTitle
                              .copyWith(color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(session.fullName, style: AppTypography.sectionTitle),
                            Text('${session.role} · ${session.hubName}',
                                style: AppTypography.meta),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppColors.primary,
                    title: Text('Dispatch & Status Sounds', style: AppTypography.body),
                    subtitle: Text(
                      soundService.isMuted
                          ? 'Muted — haptics only'
                          : 'Audio feedback enabled',
                      style: AppTypography.meta,
                    ),
                    value: !soundService.isMuted,
                    onChanged: (enabled) {
                      setModalState(() => soundService.setMuted(!enabled));
                      if (enabled) {
                        soundService.play(WarehouseSound.statusUpdated);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  SecondaryActionButton(
                    label: 'Sign Out',
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      context.read<AuthBloc>().add(const AuthLogoutRequested());
                    },
                  ),
                ],
              ),
              ),
            );
          },
        );
      },
    );
  }

  void _showTopNotificationsPanel(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss notifications',
      barrierColor: Colors.black.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, _, _) {
        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Hub Notifications & Alerts',
                          style: AppTypography.sectionTitle,
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _AlertRow(
                      title: 'INW-2040 awaiting QC at Dock 2',
                      subtitle: 'Osram Opto Supply · +220 units',
                      tone: StatusTone.warning,
                      onTap: () {
                        Navigator.of(dialogContext).pop();
                        onNavigateTab(1);
                      },
                    ),
                    const SizedBox(height: 10),
                    _AlertRow(
                      title: 'LC-DRV-24V critical stock (14 units)',
                      subtitle: 'Bay B-04 · Reorder threshold 50',
                      tone: StatusTone.critical,
                      onTap: () {
                        Navigator.of(dialogContext).pop();
                        onOpenLowStock();
                      },
                    ),
                    const SizedBox(height: 16),
                    SecondaryActionButton(
                      label: 'Dismiss',
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.25),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.title,
    required this.subtitle,
    required this.tone,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final StatusTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            StatusPill(
              label: tone == StatusTone.critical ? 'Critical' : 'Pending',
              tone: tone,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.body),
                  Text(subtitle, style: AppTypography.meta),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}

class _StockHeroCard extends StatelessWidget {
  const _StockHeroCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final otherPercent = (100 -
            summary.driversPercent -
            summary.trackPercent -
            summary.downlightsPercent)
        .clamp(4, 50);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkCard.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Total stock value',
                style: AppTypography.body.copyWith(color: Colors.white70),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.successTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      size: 14,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '+${summary.growthPercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: summary.totalStockValueThousands),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Text(
                '\$${value.toStringAsFixed(1)}k',
                style: AppTypography.kpiHero,
              );
            },
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            builder: (context, factor, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      Flexible(
                        flex: (summary.driversPercent * factor).round().clamp(1, 100),
                        child: Container(color: AppColors.segmentDrivers),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        flex: (summary.trackPercent * factor).round().clamp(1, 100),
                        child: Container(color: AppColors.segmentTrack),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        flex: (summary.downlightsPercent * factor).round().clamp(1, 100),
                        child: Container(color: AppColors.segmentDownlights),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        flex: otherPercent,
                        child: Container(color: AppColors.darkCardTrack),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: AppColors.segmentDrivers,
                label: 'Drivers ${summary.driversPercent}%',
              ),
              _LegendDot(
                color: AppColors.segmentTrack,
                label: 'Track ${summary.trackPercent}%',
              ),
              _LegendDot(
                color: AppColors.segmentDownlights,
                label: 'Downlights ${summary.downlightsPercent}%',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.meta.copyWith(color: Colors.white70),
        ),
      ],
    );
  }
}

class _MetricTileCard extends StatelessWidget {
  const _MetricTileCard({
    required this.value,
    required this.subtitle,
    required this.iconBg,
    required this.iconColor,
    required this.animType,
    required this.onTap,
  });

  final int value;
  final String subtitle;
  final Color iconBg;
  final Color iconColor;
  final UseAnimType animType;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: UseAnimationIcon(
                  type: animType,
                  size: 22,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 12),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: value),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, count, _) => Text(
                  '$count',
                  style: AppTypography.kpiMetric,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(subtitle, style: AppTypography.meta),
        ],
      ),
    );
  }
}

class _LowStockBanner extends StatelessWidget {
  const _LowStockBanner({
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      onTap: onTap,
      color: AppColors.warningTint,
      borderColor: AppColors.warning.withValues(alpha: 0.25),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const UseAnimationIcon(
              type: UseAnimType.alertTriangle,
              size: 22,
              color: AppColors.warning,
              repeat: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count SKUs low on stock',
                  style: AppTypography.cardTitle,
                ),
                const SizedBox(height: 2),
                Text('Reorder needed', style: AppTypography.meta),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _RecentMovementsCard extends StatelessWidget {
  const _RecentMovementsCard({
    required this.movements,
    required this.onTapItem,
  });

  final List<MovementItem> movements;
  final ValueChanged<MovementItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          for (var i = 0; i < movements.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, color: AppColors.divider),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onTapItem(movements[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: movements[i].direction == MovementDirection.inward
                            ? AppColors.successTint
                            : AppColors.infoTint,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      alignment: Alignment.center,
                      child: UseAnimationIcon(
                        type: movements[i].direction == MovementDirection.inward
                            ? UseAnimType.arrowDown
                            : UseAnimType.truck,
                        size: 22,
                        color: movements[i].direction == MovementDirection.inward
                            ? AppColors.success
                            : AppColors.info,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(movements[i].id, style: AppTypography.cardTitle),
                          const SizedBox(height: 2),
                          Text(movements[i].partnerName, style: AppTypography.meta),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          movements[i].deltaUnits >= 0
                              ? '+${movements[i].deltaUnits}'
                              : '${movements[i].deltaUnits}',
                          style: AppTypography.cardTitle,
                        ),
                        const SizedBox(height: 4),
                        StatusPill(
                          label: movements[i].statusLabel,
                          tone: movements[i].direction == MovementDirection.inward
                              ? StatusTone.success
                              : StatusTone.info,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
