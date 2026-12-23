import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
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
    required this.onNavigatePageKey,
    required this.onOpenCustomers,
    required this.onOpenUsers,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final ValueChanged<String> onNavigatePageKey;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenUsers;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final topInset = MediaQuery.paddingOf(context).top;
        final curvedHeaderHeight = topInset + 116;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            context.read<DashboardBloc>().add(const DashboardLoaded());
          },
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              Stack(
                children: [
                  Container(
                    height: curvedHeaderHeight,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: AppColors.appBarGradient,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(AppSpacing.appBarRadius),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          topInset + 16,
                          20,
                          12,
                        ),
                        child: _HeaderRow(
                          session: session,
                          soundService: soundService,
                          onNavigatePageKey: onNavigatePageKey,
                          onOpenCustomers: onOpenCustomers,
                          onOpenUsers: onOpenUsers,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: _buildBody(context, state),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, DashboardState state) {
    if (state.status == DashboardStatus.loading && state.summary == null) {
      return const DashboardSkeleton();
    }
    if (state.status == DashboardStatus.failure && state.summary == null) {
      return WarehouseErrorCard(
        title: 'Could not load dashboard',
        subtitle: state.errorMessage ?? 'Check your connection.',
        onRetry: () =>
            context.read<DashboardBloc>().add(const DashboardLoaded()),
      );
    }
    final summary = state.summary;
    if (summary == null) return const SizedBox.shrink();

    final kpis = summary.kpis;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StockHeroCard(summary: summary),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _StatTileCard(
                label: 'Inward entries',
                value: kpis.totalInwards,
                iconBg: AppColors.successTint,
                iconColor: AppColors.success,
                icon: LucideGlyph.arrowDownToLine,
                onTap: session.hasAccess(PageAccessKey.inward)
                    ? () => onNavigatePageKey(PageAccessKey.inward)
                    : null,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _StatTileCard(
                label: 'Outward entries',
                value: kpis.totalOutwards,
                iconBg: AppColors.infoTint,
                iconColor: AppColors.info,
                icon: LucideGlyph.truck,
                onTap: session.hasAccess(PageAccessKey.outward)
                    ? () => onNavigatePageKey(PageAccessKey.outward)
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _InwardBreakdownCard(kpis: kpis),
        if (kpis.pendingInwards + kpis.partialInwards > 0) ...[
          const SizedBox(height: AppSpacing.md),
          _PendingStockBanner(
            pendingCount: kpis.pendingInwards,
            partialCount: kpis.partialInwards,
            onTap: session.hasAccess(PageAccessKey.inward)
                ? () => onNavigatePageKey(PageAccessKey.inward)
                : onOpenCustomers,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _StockBalanceCard(summary: summary),
        const SizedBox(height: AppSpacing.md),
        _RecentInwardsCard(
          recentInwards: summary.recentInwards,
          onTapItem: (_) {
            if (session.hasAccess(PageAccessKey.inward)) {
              onNavigatePageKey(PageAccessKey.inward);
            }
          },
        ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.session,
    required this.soundService,
    required this.onNavigatePageKey,
    required this.onOpenCustomers,
    required this.onOpenUsers,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final ValueChanged<String> onNavigatePageKey;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenUsers;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _showOperatorSheet(context),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/images/nmt_logo.png',
              width: 32,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome',
                style: AppTypography.meta.copyWith(
                  color: AppColors.lightTextOnDark,
                ),
              ),
              Text(
                session.firstName,
                style: AppTypography.cardTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => _showTopNotificationsPanel(context),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const AppLucideIcon(
                  LucideGlyph.bell,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.accentOrange,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.darkCard, width: 1.5),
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
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryTint,
                            shape: BoxShape.circle,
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
                              Text(session.fullName,
                                  style: AppTypography.sectionTitle),
                              Text(
                                '@${session.username} · ${session.role.toUpperCase()}',
                                style: AppTypography.meta,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (session.hasAccess(PageAccessKey.customer) ||
                        session.isAdmin) ...[
                      const SizedBox(height: 16),
                      if (session.hasAccess(PageAccessKey.customer))
                        _SheetNavTile(
                          icon: LucideGlyph.user,
                          title: 'Customers & Item Assignments',
                          subtitle: 'Manage customer profiles and plating items',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenCustomers();
                          },
                        ),
                      if (session.isAdmin) ...[
                        const SizedBox(height: 8),
                        _SheetNavTile(
                          icon: LucideGlyph.shieldCheck,
                          title: 'Users & Access Control',
                          subtitle: 'Manage operators, roles, and page permissions',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenUsers();
                          },
                        ),
                      ],
                    ],
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primary,
                      title: Text('Sound Feedback', style: AppTypography.body),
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
                        context
                            .read<AuthBloc>()
                            .add(const AuthLogoutRequested());
                      },
                    ),
                  ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showTopNotificationsPanel(BuildContext context) {
    final summary = context.read<DashboardBloc>().state.summary;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss notifications',
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.45),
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
                      color: AppColors.textPrimary.withValues(alpha: 0.14),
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
                          'Live Plant Summary',
                          style: AppTypography.sectionTitle,
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: const AppLucideIcon(
                            LucideGlyph.x,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (summary != null) ...[
                      _AlertRow(
                        title:
                            '${summary.kpis.pendingInwards} Pending · ${summary.kpis.partialInwards} Partial inwards',
                        subtitle: 'Ready for outward dispatch',
                        tone: StatusTone.warning,
                        onTap: session.hasAccess(PageAccessKey.inward)
                            ? () {
                                Navigator.of(dialogContext).pop();
                                onNavigatePageKey(PageAccessKey.inward);
                              }
                            : null,
                      ),
                      const SizedBox(height: 10),
                      _AlertRow(
                        title:
                            '${summary.kpis.totalItems} Items · ${summary.kpis.totalCustomers} Customers',
                        subtitle: 'Connected to New Maruti Techno API',
                        tone: StatusTone.info,
                        onTap: session.hasAccess(PageAccessKey.customer)
                            ? () {
                                Navigator.of(dialogContext).pop();
                                onOpenCustomers();
                              }
                            : null,
                      ),
                    ] else
                      Text(
                        'Pull down to refresh live warehouse KPIs.',
                        style: AppTypography.bodyMuted,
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

class _SheetNavTile extends StatelessWidget {
  const _SheetNavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final LucideGlyph icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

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
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primaryTint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppLucideIcon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.cardTitle),
                  Text(subtitle, style: AppTypography.meta),
                ],
              ),
            ),
            const AppLucideIcon(
              LucideGlyph.chevronRight,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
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
              label: tone == StatusTone.warning ? 'Pending' : 'Live',
              tone: tone,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.cardTitle),
                  Text(subtitle, style: AppTypography.meta),
                ],
              ),
            ),
            if (onTap != null)
              const AppLucideIcon(
                LucideGlyph.chevronRight,
                size: 18,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}

class _StockHeroCard extends StatefulWidget {
  const _StockHeroCard({required this.summary});

  final DashboardSummary summary;

  @override
  State<_StockHeroCard> createState() => _StockHeroCardState();
}

class _StockHeroCardState extends State<_StockHeroCard>
    with TickerProviderStateMixin {
  late final AnimationController _drawCtrl;
  late final AnimationController _fillCtrl;
  late final AnimationController _ringCtrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _drawCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowMotion = AppMotion.enabled(context);
    if (allowMotion && !_started) {
      _started = true;
      _drawCtrl.forward(from: 0);
      _fillCtrl.forward(from: 0);
      _ringCtrl.repeat();
    } else if (!allowMotion) {
      _drawCtrl.value = 1.0;
      _fillCtrl.value = 1.0;
      _ringCtrl.stop();
      _ringCtrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _drawCtrl.dispose();
    _fillCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);
    final summary = widget.summary;
    final kpis = summary.kpis;
    final points = summary.stockBalance.isEmpty
        ? const [0.25, 0.38, 0.28, 0.53, 0.47, 0.72, 0.85]
        : _buildTrendPoints(summary.stockBalance);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.orangeButtonGradient,
        borderRadius: BorderRadius.circular(AppSpacing.heroCardRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.buttonGradientEnd.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Remaining stock balance',
                      style: AppTypography.meta.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppColors.heroLabelTint,
                      ),
                    ),
                    Text(
                      '${summary.totalRemainingPcs} pcs',
                      style: AppTypography.stockValueHero,
                    ),
                    Text(
                      '${summary.totalRemainingKg.toStringAsFixed(3)} kg in stock',
                      style: AppTypography.meta.copyWith(
                        color: AppColors.heroLabelTint,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${kpis.totalItems} items · ${kpis.totalCustomers} cust.',
                  style: AppTypography.badge.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 64,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: Listenable.merge([_drawCtrl, _fillCtrl, _ringCtrl]),
              builder: (context, _) {
                final drawT = allowMotion
                    ? Curves.easeOut.transform(_drawCtrl.value)
                    : 1.0;
                final fillRaw = ((_fillCtrl.value - 0.25) / 0.75).clamp(0.0, 1.0);
                final fillT = allowMotion
                    ? Curves.easeOut.transform(fillRaw)
                    : 1.0;
                final ringT = allowMotion
                    ? Curves.easeOut.transform(_ringCtrl.value)
                    : 0.0;

                return CustomPaint(
                  painter: _SparklinePainter(
                    points: points,
                    drawProgress: drawT,
                    fillOpacity: fillT,
                    ringProgress: ringT,
                    showPulse: allowMotion,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<double> _buildTrendPoints(List<StockBalanceItem> items) {
    final values = items
        .take(7)
        .map((e) => e.remainingPcs.toDouble() + e.remainingKg)
        .toList();
    if (values.length < 2) {
      return const [0.35, 0.55, 0.45, 0.72, 0.65, 0.85];
    }
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    if (maxVal <= 0) {
      return List.filled(values.length, 0.2);
    }
    return values.map((v) => (v / maxVal).clamp(0.15, 0.95)).toList();
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.points,
    required this.drawProgress,
    required this.fillOpacity,
    required this.ringProgress,
    required this.showPulse,
  });

  final List<double> points;
  final double drawProgress;
  final double fillOpacity;
  final double ringProgress;
  final bool showPulse;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const padX = 8.0;
    const topPad = 10.0;
    const bottomPad = 12.0;
    final usableW = size.width - padX * 2;
    final usableH = size.height - topPad - bottomPad;

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = padX + usableW * (i / (points.length - 1));
      final y = topPad + usableH * (1 - points[i].clamp(0.0, 1.0));
      coords.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    if (fillOpacity > 0) {
      final fillPath = Path.from(linePath)
        ..lineTo(coords.last.dx, size.height)
        ..lineTo(coords.first.dx, size.height)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.35 * fillOpacity),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(fillPath, fillPaint);
    }

    final linePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    if (drawProgress >= 1.0) {
      canvas.drawPath(linePath, linePaint);
    } else if (drawProgress > 0) {
      for (final metric in linePath.computeMetrics()) {
        final partial = metric.extractPath(0, metric.length * drawProgress);
        canvas.drawPath(partial, linePaint);
      }
    }

    final tip = coords.last;
    if (showPulse) {
      final ringRadius = 4.5 * (1.0 + 1.8 * ringProgress);
      final ringOpacity = 0.6 * (1.0 - ringProgress);
      canvas.drawCircle(
        tip,
        ringRadius,
        Paint()..color = Colors.white.withValues(alpha: ringOpacity),
      );
    }
    canvas.drawCircle(tip, 4.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.drawProgress != drawProgress ||
      oldDelegate.fillOpacity != fillOpacity ||
      oldDelegate.ringProgress != ringProgress ||
      oldDelegate.showPulse != showPulse ||
      oldDelegate.points != points;
}

class _StatTileCard extends StatelessWidget {
  const _StatTileCard({
    required this.label,
    required this.value,
    required this.iconBg,
    required this.iconColor,
    required this.icon,
    this.onTap,
  });

  final String label;
  final int value;
  final Color iconBg;
  final Color iconColor;
  final LucideGlyph icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppLucideIcon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('$value', style: AppTypography.statValue),
        ],
      ),
    );
  }
}

class _InwardBreakdownCard extends StatefulWidget {
  const _InwardBreakdownCard({required this.kpis});

  final DashboardKpis kpis;

  @override
  State<_InwardBreakdownCard> createState() => _InwardBreakdownCardState();
}

class _InwardBreakdownCardState extends State<_InwardBreakdownCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowMotion = AppMotion.enabled(context);
    if (allowMotion && !_started) {
      _started = true;
      _ctrl.forward(from: 0);
    } else if (!allowMotion) {
      _ctrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);
    final kpis = widget.kpis;
    final maxVal = [
      kpis.pendingInwards,
      kpis.partialInwards,
      kpis.completedInwards,
      kpis.totalItems,
      kpis.totalCustomers,
      kpis.totalOutwards,
      1,
    ].reduce((a, b) => a > b ? a : b);

    final cols = [
      (label: 'Pending', value: kpis.pendingInwards, color: AppColors.stockLow, highlight: false),
      (label: 'Partial', value: kpis.partialInwards, color: AppColors.info, highlight: false),
      (label: 'Done', value: kpis.completedInwards, color: AppColors.stockHealthy, highlight: false),
      (label: 'Outward', value: kpis.totalOutwards, color: AppColors.chartOutward, highlight: true),
      (label: 'Items', value: kpis.totalItems, color: AppColors.chartInward, highlight: false),
      (label: 'Clients', value: kpis.totalCustomers, color: AppColors.lightOrange, highlight: false),
    ];

    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);

    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Activities', style: AppTypography.sectionTitle),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Live totals',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = allowMotion ? barCurve.transform(_ctrl.value) : 1.0;
              return Row(
                children: cols.map((c) {
                  final ratio = (c.value / maxVal).clamp(0.08, 1.0);
                  return Expanded(
                    child: Container(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      decoration: BoxDecoration(
                        color: c.highlight
                            ? AppColors.todayChartTint
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 88,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 14,
                                height: (88 * ratio * t).clamp(4.0, 88.0),
                                decoration: BoxDecoration(
                                  color: c.color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${c.value}',
                            style: AppTypography.badge.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            c.label,
                            style: AppTypography.badge.copyWith(
                              fontWeight: c.highlight
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: c.highlight
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PendingStockBanner extends StatelessWidget {
  const _PendingStockBanner({
    required this.pendingCount,
    required this.partialCount,
    required this.onTap,
  });

  final int pendingCount;
  final int partialCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      onTap: onTap,
      color: AppColors.lowStockCardBg,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.warningTint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const AppLucideIcon(
              LucideGlyph.alertTriangle,
              size: 18,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pendingCount pending · $partialCount partial inwards',
                  style: AppTypography.cardTitle.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 2),
                Text('Available for outward dispatch',
                    style: AppTypography.meta),
              ],
            ),
          ),
          const AppLucideIcon(
            LucideGlyph.chevronRight,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _StockBalanceCard extends StatelessWidget {
  const _StockBalanceCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final items = summary.stockBalance;
    final maxScore = items.isEmpty
        ? 1.0
        : items
            .map((e) => e.remainingPcs.toDouble() + e.remainingKg)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1.0, double.infinity);

    const barColors = [
      AppColors.segmentDrivers,
      AppColors.segmentTrack,
      AppColors.segmentDownlights,
    ];

    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Stock balance', style: AppTypography.sectionTitle),
              ),
              Text(
                '${summary.kpis.totalItems} items',
                style: AppTypography.meta,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text('No remaining stock yet.', style: AppTypography.meta)
          else
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 118,
                    child: Text(
                      items[i].itemName,
                      style: AppTypography.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: ((items[i].remainingPcs + items[i].remainingKg) /
                                maxScore)
                            .clamp(0.06, 1.0),
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceMuted,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          barColors[i % barColors.length],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${items[i].remainingPcs}p · ${items[i].remainingKg.toStringAsFixed(1)}kg',
                    style: AppTypography.meta.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}

class _RecentInwardsCard extends StatelessWidget {
  const _RecentInwardsCard({
    required this.recentInwards,
    required this.onTapItem,
  });

  final List<RecentInwardItem> recentInwards;
  final ValueChanged<RecentInwardItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent inwards', style: AppTypography.sectionTitle),
          const SizedBox(height: 12),
          if (recentInwards.isEmpty)
            Text('No recent inward entries.', style: AppTypography.meta)
          else
            for (var i = 0; i < recentInwards.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onTapItem(recentInwards[i]),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _tintForStatus(recentInwards[i].status),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppLucideIcon(
                        LucideGlyph.arrowDownToLine,
                        size: 18,
                        color: _colorForStatus(recentInwards[i].status),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recentInwards[i].inwardNo,
                            style:
                                AppTypography.cardTitle.copyWith(fontSize: 12.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            recentInwards[i].customerName,
                            style: AppTypography.meta,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          recentInwards[i].entryDate,
                          style: AppTypography.meta,
                        ),
                        const SizedBox(height: 4),
                        StatusPill(
                          label: _labelForStatus(recentInwards[i].status),
                          tone: _toneForStatus(recentInwards[i].status),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  static Color _tintForStatus(String s) => switch (s.toLowerCase()) {
        'completed' => AppColors.successTint,
        'partial' => AppColors.infoTint,
        _ => AppColors.warningTint,
      };

  static Color _colorForStatus(String s) => switch (s.toLowerCase()) {
        'completed' => AppColors.success,
        'partial' => AppColors.info,
        _ => AppColors.warning,
      };

  static StatusTone _toneForStatus(String s) => switch (s.toLowerCase()) {
        'completed' => StatusTone.success,
        'partial' => StatusTone.info,
        _ => StatusTone.warning,
      };

  static String _labelForStatus(String s) => switch (s.toLowerCase()) {
        'completed' => 'Completed',
        'partial' => 'Partial',
        _ => 'Pending',
      };
}
