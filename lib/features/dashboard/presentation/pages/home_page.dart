import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/utils/date_formatters.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/profile/presentation/pages/profile_page.dart';

const List<BoxShadow> _kHomeCardShadow = [
  BoxShadow(
    color: Color(0x0E111827),
    blurRadius: 24,
    offset: Offset(0, 8),
  ),
  BoxShadow(
    color: Color(0x06111827),
    blurRadius: 6,
    offset: Offset(0, 2),
  ),
];

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.session,
    required this.soundService,
    required this.onNavigatePageKey,
    required this.onOpenCustomers,
    required this.onOpenUsers,
    this.onOpenPi,
    this.onOpenInventory,
    this.onOpenEmployees,
    this.onOpenReports,
    this.onOpenHistory,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final ValueChanged<String> onNavigatePageKey;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenUsers;
  final VoidCallback? onOpenPi;
  final VoidCallback? onOpenInventory;
  final VoidCallback? onOpenEmployees;
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.homeCanvas,
      child: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          final topInset = MediaQuery.paddingOf(context).top;

          return Stack(
            children: [
              // Seamless warm-orange ambient backdrop confined strictly to the upper header area.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 290,
                child: const _WarmHeaderBackdrop(),
              ),
              Column(
                children: [
                  // Pinned top row so pull-to-refresh glides cleanly beneath without a white gap.
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 12),
                    child: _TopBrandBar(
                      session: session,
                      onOpenProfile: () => _showOperatorSheet(context),
                      onOpenNotifications: () =>
                          _showTopNotificationsPanel(context),
                      onOpenCustomers: session.hasAccess(PageAccessKey.customer)
                          ? onOpenCustomers
                          : null,
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.homeOrangeStrong,
                      backgroundColor: AppColors.homeCard,
                      onRefresh: () async {
                        context
                            .read<DashboardBloc>()
                            .add(const DashboardLoaded());
                      },
                      child: ListView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 104,
                        ),
                        children: [
                          _buildBody(context, state),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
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
    final sections = <Widget>[
      _StockHeroCard(summary: summary),
      const SizedBox(height: 18),
      _QuickActionsRow(
        session: session,
        onNavigatePageKey: onNavigatePageKey,
        onOpenCustomers: onOpenCustomers,
        onOpenPi: onOpenPi,
        onOpenReports: onOpenReports,
        onOpenMore: () => _showOperatorSheet(context),
      ),
      const SizedBox(height: 20),
      _QuickOverviewGrid(
        kpis: kpis,
        dailyActivity: summary.dailyActivity,
        session: session,
        onNavigatePageKey: onNavigatePageKey,
      ),
      if (session.hasAccess(PageAccessKey.employees)) ...[
        const SizedBox(height: 14),
        _EmployeesTodayCard(
          employeesToday: summary.employeesToday,
          onTap: onOpenEmployees,
        ),
      ],
      if (summary.dailyActivity.isNotEmpty) ...[
        const SizedBox(height: 16),
        _DailyActivityChartCard(points: summary.dailyActivity),
      ],
      if (kpis.pendingInwards + kpis.partialInwards > 0) ...[
        const SizedBox(height: 12),
        _PendingStockBanner(
          pendingCount: kpis.pendingInwards,
          partialCount: kpis.partialInwards,
          onTap: session.hasAccess(PageAccessKey.inward)
              ? () => onNavigatePageKey(PageAccessKey.inward)
              : onOpenCustomers,
        ),
      ],
      if (summary.inventoryAlerts.isNotEmpty) ...[
        const SizedBox(height: 10),
        _InventoryAlertBanner(
          alerts: summary.inventoryAlerts,
          onTap: (session.hasAccess(PageAccessKey.inventory) ||
                  session.hasAccess(PageAccessKey.outward))
              ? onOpenInventory
              : null,
        ),
      ],
      if (summary.piMonthly.isNotEmpty &&
          session.hasAccess(PageAccessKey.pi)) ...[
        const SizedBox(height: 16),
        _PiMonthlyChartCard(
          points: summary.piMonthly,
          onTapOpenPi: onOpenPi,
        ),
      ],
      const SizedBox(height: 16),
      _StockBalanceCard(
        summary: summary,
        onTapItem: (item) =>
            _showItemDrilldownSheet(context, item.itemId, item.itemName),
      ),
      if (summary.allItems.isNotEmpty) ...[
        const SizedBox(height: 16),
        _AllItemsActivityCard(
          items: summary.allItems,
          onTapItem: (item) =>
              _showItemDrilldownSheet(context, item.id, item.name),
        ),
      ],
      const SizedBox(height: 16),
      _RecentInwardsCard(
        recentInwards: summary.recentInwards24h.isNotEmpty
            ? summary.recentInwards24h
            : summary.recentInwards,
        onTapItem: (_) {
          if (session.hasAccess(PageAccessKey.inward)) {
            onNavigatePageKey(PageAccessKey.inward);
          }
        },
      ),
    ];

    return _HomeAnimatedBody(children: sections);
  }

  void _showOperatorSheet(BuildContext context) {
    final summary = context.read<DashboardBloc>().state.summary;
    AuthBloc? authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      authBloc = null;
    }

    final allowMotion = AppMotion.enabled(context);
    final profileWidget = ProfilePage(
      session: session,
      soundService: soundService,
      summary: summary,
      onOpenCustomers: onOpenCustomers,
      onOpenUsers: onOpenUsers,
      onOpenPi: onOpenPi,
      onOpenInventory: onOpenInventory,
      onOpenEmployees: onOpenEmployees,
      onOpenReports: onOpenReports,
      onOpenHistory: onOpenHistory,
    );

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration:
            allowMotion ? const Duration(milliseconds: 300) : Duration.zero,
        reverseTransitionDuration:
            allowMotion ? const Duration(milliseconds: 220) : Duration.zero,
        pageBuilder: (routeContext, _, _) {
          if (authBloc != null) {
            return BlocProvider<AuthBloc>.value(
              value: authBloc,
              child: profileWidget,
            );
          }
          return profileWidget;
        },
        transitionsBuilder: (context, animation, _, child) {
          if (!allowMotion) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _showTopNotificationsPanel(BuildContext context) {
    final summary = context.read<DashboardBloc>().state.summary;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss notifications',
      barrierColor: AppColors.homeInk.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 260),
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
                  color: AppColors.homeCanvas,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.homeBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.homeInk.withValues(alpha: 0.12),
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
                          'Notifications',
                          style: AppTypography.sectionTitle.copyWith(
                            color: AppColors.homeInk,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: const AppLucideIcon(
                            LucideGlyph.x,
                            size: 18,
                            color: AppColors.homeMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (summary != null) ...[
                      _NotificationAvatarRow(
                        icon: LucideGlyph.arrowDownToLine,
                        avatarBg: const Color(0xFFFFF1E6),
                        avatarFg: const Color(0xFFEA580C),
                        title: 'Pending',
                        count: '${summary.kpis.pendingInwards}',
                        onTap: session.hasAccess(PageAccessKey.inward)
                            ? () {
                                Navigator.of(dialogContext).pop();
                                onNavigatePageKey(PageAccessKey.inward);
                              }
                            : null,
                      ),
                      const SizedBox(height: 10),
                      _NotificationAvatarRow(
                        icon: LucideGlyph.slidersHorizontal,
                        avatarBg: const Color(0xFFFEF3C7),
                        avatarFg: const Color(0xFFD97706),
                        title: 'Partial',
                        count: '${summary.kpis.partialInwards}',
                        onTap: session.hasAccess(PageAccessKey.inward)
                            ? () {
                                Navigator.of(dialogContext).pop();
                                onNavigatePageKey(PageAccessKey.inward);
                              }
                            : null,
                      ),
                      if (summary.inventoryAlerts.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _NotificationAvatarRow(
                          icon: LucideGlyph.alertTriangle,
                          avatarBg: const Color(0xFFFEE2E2),
                          avatarFg: const Color(0xFFDC2626),
                          title: 'Low Stock',
                          count: '${summary.inventoryAlerts.length}',
                          onTap: (session.hasAccess(PageAccessKey.inventory) ||
                                  session.hasAccess(PageAccessKey.outward))
                              ? () {
                                  Navigator.of(dialogContext).pop();
                                  onOpenInventory?.call();
                                }
                              : null,
                        ),
                      ],
                      const SizedBox(height: 10),
                      _NotificationAvatarRow(
                        icon: LucideGlyph.boxes,
                        avatarBg: const Color(0xFFE0F2FE),
                        avatarFg: const Color(0xFF0284C7),
                        title: 'Items',
                        count: '${summary.kpis.totalItems}',
                        onTap: session.hasAccess(PageAccessKey.item)
                            ? () {
                                Navigator.of(dialogContext).pop();
                                onNavigatePageKey(PageAccessKey.item);
                              }
                            : null,
                      ),
                      const SizedBox(height: 10),
                      _NotificationAvatarRow(
                        icon: LucideGlyph.users,
                        avatarBg: const Color(0xFFECFDF5),
                        avatarFg: const Color(0xFF059669),
                        title: 'Customers',
                        count: '${summary.kpis.totalCustomers}',
                        onTap: session.hasAccess(PageAccessKey.customer)
                            ? () {
                                Navigator.of(dialogContext).pop();
                                onOpenCustomers();
                              }
                            : null,
                      ),
                    ] else
                      Text(
                        'Pull down to refresh.',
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
              begin: const Offset(0, -0.2),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

Future<void> _showItemDrilldownSheet(
  BuildContext context,
  int itemId,
  String itemName,
) async {
  await showWarehouseBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WarehouseSheetHeader(
            title: '$itemName · Entries',
            onClose: () => Navigator.of(sheetContext).maybePop(),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: FutureBuilder(
              future: sl<GetDashboardItemDrilldown>()(itemId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox(
                    height: 140,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.homeOrangeStrong,
                      ),
                    ),
                  );
                }
                return snapshot.data!.fold(
                  onFailure: (f) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(f.message, style: AppTypography.meta),
                  ),
                  onSuccess: (drilldown) => SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Inwards (${drilldown.inwards.length}) · Outwards (${drilldown.outwards.length}) · Purchases (${drilldown.purchases.length})',
                          style: AppTypography.meta,
                        ),
                        const SizedBox(height: 12),
                        if (drilldown.inwards.isEmpty &&
                            drilldown.outwards.isEmpty &&
                            drilldown.purchases.isEmpty)
                          Text(
                            'No linked entries found for this item.',
                            style: AppTypography.meta,
                          ),
                        for (final row in drilldown.inwards.take(6))
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Inward ${row['inwardNo'] ?? ''} · ${row['customerName'] ?? ''}',
                              style: AppTypography.cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${formatDisplayDate((row['entryDate'] ?? '').toString())} · Qty ${row['qty'] ?? ''}',
                              style: AppTypography.meta,
                            ),
                          ),
                        for (final row in drilldown.outwards.take(6))
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Outward ${row['outwardNo'] ?? ''} · ${row['customerName'] ?? ''}',
                              style: AppTypography.cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${formatDisplayDate((row['entryDate'] ?? '').toString())} · Qty ${row['qty'] ?? ''}',
                              style: AppTypography.meta,
                            ),
                          ),
                        for (final row in drilldown.purchases.take(6))
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'PI ${row['challanNo'] ?? ''} · ${row['supplierName'] ?? ''}',
                              style: AppTypography.cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${formatDisplayDate((row['entryDate'] ?? '').toString())} · Qty ${row['qty'] ?? ''}',
                              style: AppTypography.meta,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );
}

class _WarmHeaderBackdrop extends StatelessWidget {
  const _WarmHeaderBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.48, 0.82, 1.0],
                colors: [
                  Color(0xFFFFE2CC),
                  Color(0xFFFFF0E4),
                  Color(0xFFFAF6F2),
                  AppColors.homeCanvas,
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.85, -0.75),
                radius: 1.15,
                colors: [
                  const Color(0xFFFB7B1E).withValues(alpha: 0.24),
                  const Color(0xFFFB7B1E).withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.85, -0.5),
                radius: 0.95,
                colors: [
                  const Color(0xFFEA580C).withValues(alpha: 0.12),
                  const Color(0xFFEA580C).withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBrandBar extends StatelessWidget {
  const _TopBrandBar({
    required this.session,
    required this.onOpenProfile,
    required this.onOpenNotifications,
    this.onOpenCustomers,
  });

  final UserSession session;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenNotifications;
  final VoidCallback? onOpenCustomers;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onOpenProfile,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3A12).withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/images/nmt_logo.png',
              width: 28,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenProfile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Welcome',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF7A5F4D),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  session.firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.25,
                    color: const Color(0xFF1A130E),
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (onOpenCustomers != null) ...[
          _HeaderCircleButton(
            glyph: LucideGlyph.users,
            onTap: onOpenCustomers!,
          ),
          const SizedBox(width: 8),
        ],
        Stack(
          clipBehavior: Clip.none,
          children: [
            _HeaderCircleButton(
              glyph: LucideGlyph.bell,
              onTap: onOpenNotifications,
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.homeOrange,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
        _HeaderCircleButton(
          glyph: LucideGlyph.moreHorizontal,
          onTap: onOpenProfile,
        ),
      ],
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.glyph,
    required this.onTap,
  });

  final LucideGlyph glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3A12).withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: AppLucideIcon(
          glyph,
          size: 18,
          strokeWidth: 1.75,
          color: const Color(0xFF1A130E),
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
    final kpis = summary.kpis;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Remaining stock balance',
            style: AppTypography.bodyMuted.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF7A5F4D),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '${summary.totalRemainingPcs} pcs',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.stockValueHero.copyWith(
                    fontSize: 35,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.0,
                    color: const Color(0xFF18120E),
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C3A12).withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  '${summary.totalRemainingKg.toStringAsFixed(3)} kg',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.homeOrangeStrong,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _HeroMetaChip(value: '${kpis.totalItems}', label: 'Items'),
              _HeroMetaChip(
                value: '${kpis.totalCustomers}',
                label: 'Customers',
              ),
              _HeroMetaChip(
                value: '${kpis.totalSuppliers}',
                label: 'Suppliers',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetaChip extends StatelessWidget {
  const _HeroMetaChip({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.70),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppTypography.badge.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A130E),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.meta.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF7A5F4D),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.session,
    required this.onNavigatePageKey,
    required this.onOpenCustomers,
    required this.onOpenMore,
    this.onOpenPi,
    this.onOpenReports,
  });

  final UserSession session;
  final ValueChanged<String> onNavigatePageKey;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenMore;
  final VoidCallback? onOpenPi;
  final VoidCallback? onOpenReports;

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionSpec>[
      if (session.hasAccess(PageAccessKey.inward))
        _QuickActionSpec(
          icon: LucideGlyph.arrowDownLeft,
          label: 'Inward',
          isPrimary: true,
          onTap: () => onNavigatePageKey(PageAccessKey.inward),
        ),
      if (session.hasAccess(PageAccessKey.outward))
        _QuickActionSpec(
          icon: LucideGlyph.arrowUpRight,
          label: 'Outward',
          iconBg: const Color(0xFFE0F2FE),
          iconColor: const Color(0xFF0284C7),
          onTap: () => onNavigatePageKey(PageAccessKey.outward),
        ),
      if (session.hasAccess(PageAccessKey.item))
        _QuickActionSpec(
          icon: LucideGlyph.boxes,
          label: 'Items',
          iconBg: const Color(0xFFF3E8FF),
          iconColor: const Color(0xFF7C3AED),
          onTap: () => onNavigatePageKey(PageAccessKey.item),
        ),
      if (session.hasAccess(PageAccessKey.pi) && onOpenPi != null)
        _QuickActionSpec(
          icon: LucideGlyph.receipt,
          label: 'PI',
          iconBg: const Color(0xFFFEF3C7),
          iconColor: const Color(0xFFD97706),
          onTap: onOpenPi!,
        )
      else if (session.hasAccess(PageAccessKey.customer))
        _QuickActionSpec(
          icon: LucideGlyph.users,
          label: 'Parties',
          iconBg: const Color(0xFFDCFCE7),
          iconColor: const Color(0xFF059669),
          onTap: onOpenCustomers,
        )
      else if (session.hasAccess(PageAccessKey.report) && onOpenReports != null)
        _QuickActionSpec(
          icon: LucideGlyph.barChart2,
          label: 'Reports',
          iconBg: const Color(0xFFE0E7FF),
          iconColor: const Color(0xFF2563EB),
          onTap: onOpenReports!,
        ),
      _QuickActionSpec(
        icon: LucideGlyph.user,
        label: 'Profile',
        iconBg: const Color(0xFFFCE7F3),
        iconColor: const Color(0xFFDB2777),
        onTap: onOpenMore,
      ),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final action in actions)
          Expanded(
            child: _QuickActionCircleButton(spec: action),
          ),
      ],
    );
  }
}

class _QuickActionSpec {
  const _QuickActionSpec({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
    this.iconBg,
    this.iconColor,
  });

  final LucideGlyph icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
  final Color? iconBg;
  final Color? iconColor;
}

class _QuickActionCircleButton extends StatefulWidget {
  const _QuickActionCircleButton({required this.spec});

  final _QuickActionSpec spec;

  @override
  State<_QuickActionCircleButton> createState() =>
      _QuickActionCircleButtonState();
}

class _QuickActionCircleButtonState extends State<_QuickActionCircleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);
    final isPrimary = widget.spec.isPrimary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.spec.onTap,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.93 : 1.0,
        duration: motion ? const Duration(milliseconds: 120) : Duration.zero,
        curve: Curves.easeOut,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: isPrimary ? AppColors.homeOrangeGradient : null,
                color: isPrimary
                    ? null
                    : (widget.spec.iconBg ?? AppColors.homeCard),
                shape: BoxShape.circle,
                border: isPrimary
                    ? null
                    : Border.all(color: Colors.white, width: 1.4),
                boxShadow: isPrimary
                    ? [
                        BoxShadow(
                          color: AppColors.homeOrange.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : _kHomeCardShadow,
              ),
              alignment: Alignment.center,
              child: AppLucideIcon(
                widget.spec.icon,
                size: 20,
                color: isPrimary
                    ? Colors.white
                    : (widget.spec.iconColor ?? AppColors.homeInk),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.spec.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.meta.copyWith(
                fontSize: 11,
                fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
                color: isPrimary
                    ? AppColors.homeOrangeStrong
                    : AppColors.homeInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickOverviewGrid extends StatelessWidget {
  const _QuickOverviewGrid({
    required this.kpis,
    required this.dailyActivity,
    required this.session,
    required this.onNavigatePageKey,
  });

  final DashboardKpis kpis;
  final List<DailyActivityPoint> dailyActivity;
  final UserSession session;
  final ValueChanged<String> onNavigatePageKey;

  @override
  Widget build(BuildContext context) {
    final inwardTap = session.hasAccess(PageAccessKey.inward)
        ? () => onNavigatePageKey(PageAccessKey.inward)
        : null;
    final outwardTap = session.hasAccess(PageAccessKey.outward)
        ? () => onNavigatePageKey(PageAccessKey.outward)
        : null;

    final completedRatio = kpis.totalInwards > 0
        ? (kpis.completedInwards / kpis.totalInwards).clamp(0.0, 1.0)
        : 0.0;
    final outwardDenom = math.max(kpis.totalInwards, kpis.totalOutwards);
    final dispatchRatio = outwardDenom > 0
        ? (kpis.totalOutwards / outwardDenom).clamp(0.0, 1.0)
        : 0.0;

    final barSeries = dailyActivity
        .skip(math.max(0, dailyActivity.length - 7))
        .map((p) => p.inwardCount.toDouble())
        .toList();

    final sparkSeries = dailyActivity.length >= 2
        ? dailyActivity
            .skip(math.max(0, dailyActivity.length - 8))
            .map((p) => p.outwardCount.toDouble())
            .toList()
        : const <double>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Quick Overview',
                style: AppTypography.sectionTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeInk,
                ),
              ),
            ),
            Text(
              'Live totals',
              style: AppTypography.meta.copyWith(
                fontSize: 11.5,
                color: AppColors.homeMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SoftMetricCard(
                label: 'Inward',
                value: '${kpis.totalInwards}',
                unit: 'entries',
                icon: LucideGlyph.arrowDownToLine,
                iconColor: const Color(0xFFEA580C),
                bgTop: const Color(0xFFFFFAF7),
                bgBottom: const Color(0xFFFCEDE4),
                onTap: inwardTap,
                visual: _HollowRingVisual(
                  progress: completedRatio,
                  color: const Color(0xFFEA580C),
                  trackColor: const Color(0xFFF6DFD0),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SoftMetricCard(
                label: 'Outward',
                value: '${kpis.totalOutwards}',
                unit: 'dispatched',
                icon: LucideGlyph.truck,
                iconColor: const Color(0xFF0EA5E9),
                bgTop: const Color(0xFFF7FBFF),
                bgBottom: const Color(0xFFEAF3FC),
                onTap: outwardTap,
                visual: _HollowRingVisual(
                  progress: dispatchRatio,
                  color: const Color(0xFF0EA5E9),
                  trackColor: const Color(0xFFD7E9F8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SoftMetricCard(
                label: 'Pending',
                value: '${kpis.pendingInwards}',
                unit: 'in queue',
                icon: LucideGlyph.history,
                iconColor: const Color(0xFFF59E0B),
                bgTop: const Color(0xFFFFFCF7),
                bgBottom: const Color(0xFFFAF0E0),
                onTap: inwardTap,
                visual: _MiniBarsVisual(
                  values: barSeries,
                  activeStart: const Color(0xFFFBBF24),
                  activeEnd: const Color(0xFFF59E0B),
                  mutedColor: const Color(0xFFF3DEC0),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SoftMetricCard(
                label: 'Partial',
                value: '${kpis.partialInwards}',
                unit: 'open lots',
                icon: LucideGlyph.slidersHorizontal,
                iconColor: const Color(0xFF16A34A),
                bgTop: const Color(0xFFF6FCF7),
                bgBottom: const Color(0xFFE8F6EC),
                onTap: inwardTap,
                visual: _MiniSparklineVisual(
                  values: sparkSeries,
                  lineColor: const Color(0xFF16A34A),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SoftMetricCard extends StatefulWidget {
  const _SoftMetricCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
    required this.bgTop,
    required this.bgBottom,
    required this.visual,
    this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final LucideGlyph icon;
  final Color iconColor;
  final Color bgTop;
  final Color bgBottom;
  final Widget visual;
  final VoidCallback? onTap;

  @override
  State<_SoftMetricCard> createState() => _SoftMetricCardState();
}

class _SoftMetricCardState extends State<_SoftMetricCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    final card = AnimatedScale(
      scale: (_pressed && motion) ? 0.975 : 1.0,
      duration: motion ? const Duration(milliseconds: 120) : Duration.zero,
      curve: Curves.easeOut,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.homeCard,
          borderRadius: BorderRadius.circular(22),
          boxShadow: _kHomeCardShadow,
        ),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: widget.bgBottom,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: AppLucideIcon(
                    widget.icon,
                    size: 16,
                    color: widget.iconColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.homeInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.statValue.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: AppColors.homeInk,
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.unit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.meta.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.homeMuted,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  width: 52,
                  height: 48,
                  child: Center(child: widget.visual),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (widget.onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: card,
    );
  }
}

class _HollowRingVisual extends StatelessWidget {
  const _HollowRingVisual({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);
    final target = progress.clamp(0.0, 1.0);

    return SizedBox(
      width: 46,
      height: 46,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: allowMotion ? 0.0 : target, end: target),
        duration: allowMotion ? const Duration(milliseconds: 900) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _HollowRingPainter(
              progress: value,
              color: color,
              trackColor: trackColor,
              strokeWidth: 4.5,
            ),
          );
        },
      ),
    );
  }
}

class _HollowRingPainter extends CustomPainter {
  const _HollowRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * clamped,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HollowRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

class _MiniBarsVisual extends StatelessWidget {
  const _MiniBarsVisual({
    required this.values,
    required this.activeStart,
    required this.activeEnd,
    required this.mutedColor,
  });

  final List<double> values;
  final Color activeStart;
  final Color activeEnd;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    if (maxVal <= 0) return const SizedBox.shrink();
    final count = values.length;
    final allowMotion = AppMotion.enabled(context);

    return SizedBox(
      width: 54,
      height: 44,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: allowMotion ? 0.0 : 1.0, end: 1.0),
        duration: allowMotion ? const Duration(milliseconds: 900) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(count, (i) {
              final start = (i * 0.06).clamp(0.0, 0.35);
              final local =
                  ((progress - start) / (1.0 - start)).clamp(0.0, 1.0);
              final ratio = (values[i] / maxVal).clamp(0.0, 1.0) * local;
              final isHighlight = i == count - 1;
              return Container(
                width: math.min(5.0, 42.0 / count),
                height: (40 * ratio).clamp(0.0, 40.0),
                decoration: BoxDecoration(
                  gradient: isHighlight
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [activeStart, activeEnd],
                        )
                      : null,
                  color:
                      isHighlight ? null : mutedColor.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class _MiniSparklineVisual extends StatelessWidget {
  const _MiniSparklineVisual({
    required this.values,
    required this.lineColor,
  });

  final List<double> values;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    final allowMotion = AppMotion.enabled(context);

    return SizedBox(
      width: 54,
      height: 42,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: allowMotion ? 0.0 : 1.0, end: 1.0),
        duration:
            allowMotion ? const Duration(milliseconds: 1000) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          return CustomPaint(
            painter: _MiniSparklinePainter(
              values: values,
              lineColor: lineColor,
              drawProgress: progress,
            ),
          );
        },
      ),
    );
  }
}

class _MiniSparklinePainter extends CustomPainter {
  const _MiniSparklinePainter({
    required this.values,
    required this.lineColor,
    required this.drawProgress,
  });

  final List<double> values;
  final Color lineColor;
  final double drawProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || drawProgress <= 0) return;

    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final minVal = values.reduce((a, b) => a < b ? a : b);
    final range = (maxVal - minVal) <= 0 ? 1.0 : (maxVal - minVal);
    final usableW = size.width - 8;
    final usableH = size.height - 12;

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = 2 + usableW * (i / (values.length - 1));
      final norm = ((values[i] - minVal) / range).clamp(0.0, 1.0);
      final y = 6 + usableH * (1 - norm);
      pts.add(Offset(x, y));
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, size.width * drawProgress.clamp(0.0, 1.0), size.height),
    );

    final fillPath = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.24),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniSparklinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.drawProgress != drawProgress;
}

class _EmployeesTodayCard extends StatelessWidget {
  const _EmployeesTodayCard({
    required this.employeesToday,
    this.onTap,
  });

  final EmployeesTodaySummary employeesToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final totalCount =
        employeesToday.presentCount + employeesToday.absentCount;
    final ratio = totalCount > 0 ? employeesToday.presentCount / totalCount : 0.0;

    return WarehouseCard(
      onTap: onTap,
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Employees Today',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    if (employeesToday.date.isNotEmpty)
                      Text(
                        formatDisplayDate(employeesToday.date),
                        style: AppTypography.meta.copyWith(
                          fontSize: 11,
                          color: AppColors.homeMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if (onTap != null)
                const AppLucideIcon(
                  LucideGlyph.chevronRight,
                  size: 18,
                  color: AppColors.homeMuted,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (totalCount > 0)
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: AppMotion.enabled(context) ? 0.0 : ratio,
                    end: ratio,
                  ),
                  duration: AppMotion.enabled(context)
                      ? const Duration(milliseconds: 950)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedRatio, _) {
                    return SizedBox(
                      width: 116,
                      height: 70,
                      child: CustomPaint(
                        painter: _AttendanceGaugePainter(
                          progress: animatedRatio,
                          activeColor: AppColors.homeOrange,
                          trackColor: const Color(0xFFFDE8D8),
                        ),
                        child: Align(
                          alignment: const Alignment(0, 0.72),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${(animatedRatio * 100).round()}%',
                                style: AppTypography.statValue.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.homeOrange,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Present',
                                style: AppTypography.badge.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.homeMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                )
              else
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.homeOrangeTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const AppLucideIcon(
                    LucideGlyph.users,
                    size: 22,
                    color: AppColors.homeOrange,
                  ),
                ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    _AttendanceStatRow(
                      dotColor: AppColors.homeOrange,
                      label: 'Present',
                      value: '${employeesToday.presentCount}',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F3F6),
                      ),
                    ),
                    _AttendanceStatRow(
                      dotColor: const Color(0xFFFAC7A0),
                      label: 'Absent',
                      value: '${employeesToday.absentCount}',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceStatRow extends StatelessWidget {
  const _AttendanceStatRow({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  final Color dotColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.meta.copyWith(
              fontSize: 12,
              color: AppColors.homeMuted,
            ),
          ),
        ),
        Text(
          value,
          style: AppTypography.cardTitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.homeInk,
          ),
        ),
      ],
    );
  }
}

class _AttendanceGaugePainter extends CustomPainter {
  const _AttendanceGaugePainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Segmented radial tick arc inspired by Reference 2 (31 rounded ticks across 180°).
    const tickCount = 29;
    const tickLen = 12.0;
    const tickWidth = 2.6;
    final center = Offset(size.width / 2, size.height - 6);
    final outerR = math.min(size.width / 2, size.height - 4) - 2;
    final innerR = outerR - tickLen;
    final clamped = progress.clamp(0.0, 1.0);
    final activeTicks = (clamped * tickCount).round();

    for (var i = 0; i < tickCount; i++) {
      final frac = i / (tickCount - 1);
      final angle = math.pi + math.pi * frac;
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final p1 = Offset(center.dx + cosA * innerR, center.dy + sinA * innerR);
      final p2 = Offset(center.dx + cosA * outerR, center.dy + sinA * outerR);

      final isActive = i < activeTicks;
      final color = isActive
          ? Color.lerp(
              const Color(0xFFFF9248),
              const Color(0xFFC2410C),
              clamped <= 0 ? 0 : (i / math.max(1, activeTicks - 1)),
            )!
          : const Color(0xFFECEEF2);

      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = tickWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceGaugePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}

class _DailyActivityChartCard extends StatefulWidget {
  const _DailyActivityChartCard({required this.points});

  final List<DailyActivityPoint> points;

  @override
  State<_DailyActivityChartCard> createState() =>
      _DailyActivityChartCardState();
}

class _DailyActivityChartCardState extends State<_DailyActivityChartCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final ScrollController _scrollCtrl;
  bool _started = false;
  bool _scrolledToLatest = false;
  bool _canScroll = false;
  bool _atStart = true;
  bool _atEnd = true;
  int? _selectedIdx;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _scrollCtrl = ScrollController()..addListener(_syncScrollButtons);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initScrollPosition());
  }

  void _initScrollPosition() {
    if (!mounted || !_scrollCtrl.hasClients) return;
    final max = _scrollCtrl.position.maxScrollExtent;
    if (!_scrolledToLatest && max > 0.5) {
      _scrolledToLatest = true;
      _scrollCtrl.jumpTo(max);
    }
    _syncScrollButtons();
  }

  void _syncScrollButtons() {
    if (!mounted || !_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    final max = pos.maxScrollExtent;
    final nextCan = max > 1.0;
    final nextStart = !nextCan || pos.pixels <= 1.0;
    final nextEnd = !nextCan || pos.pixels >= max - 1.0;
    if (nextCan != _canScroll || nextStart != _atStart || nextEnd != _atEnd) {
      setState(() {
        _canScroll = nextCan;
        _atStart = nextStart;
        _atEnd = nextEnd;
      });
    }
  }

  void _scrollBy(double delta) {
    if (!_scrollCtrl.hasClients) return;
    final target = (_scrollCtrl.offset + delta)
        .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
    _scrollCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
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
    _scrollCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  String _shortDayLabel(DailyActivityPoint p) {
    final raw = p.label.isNotEmpty ? p.label : p.date;
    if (raw.length >= 10 && raw.contains('-')) {
      return raw.substring(5);
    }
    return raw.length > 6 ? raw.substring(0, 6) : raw;
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final allowMotion = AppMotion.enabled(context);
    final selectedIdx = _selectedIdx != null && _selectedIdx! < points.length
        ? _selectedIdx!
        : points.length - 1;
    final selectedPoint = points[selectedIdx];
    final maxVal = points
        .map((p) =>
            p.inwardCount > p.outwardCount ? p.inwardCount : p.outwardCount)
        .fold<int>(1, (a, b) => b > a ? b : a);
    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);
    final displayDate = selectedPoint.date.isNotEmpty
        ? formatDisplayDate(selectedPoint.date)
        : _shortDayLabel(selectedPoint);

    final highestTotal = points
        .map((p) => p.inwardCount + p.outwardCount)
        .fold<int>(0, (a, b) => b > a ? b : a);
    final avgTotal = points.isEmpty
        ? 0.0
        : points.fold<int>(0, (s, p) => s + p.inwardCount + p.outwardCount) /
            points.length;

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_canScroll)
                _ChartScrollArrowButton(
                  key: const ValueKey('daily-chart-left-arrow'),
                  glyph: LucideGlyph.chevronLeft,
                  enabled: !_atStart,
                  tooltip: 'Older days',
                  onPressed: () => _scrollBy(-140),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: _canScroll
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Activities',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeInk,
                      ),
                    ),
                    Text(
                      'Last ${points.length} days',
                      style: AppTypography.meta.copyWith(
                        fontSize: 11,
                        color: AppColors.homeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (_canScroll)
                _ChartScrollArrowButton(
                  key: const ValueKey('daily-chart-right-arrow'),
                  glyph: LucideGlyph.chevronRight,
                  enabled: !_atEnd,
                  tooltip: 'Newer days',
                  onPressed: () => _scrollBy(140),
                )
              else
                Wrap(
                  spacing: 10,
                  children: const [
                    _LegendDot(color: Color(0xFFEA580C), label: 'In'),
                    _LegendDot(color: Color(0xFF0284C7), label: 'Out'),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final rawT = allowMotion ? _ctrl.value : 1.0;
              return NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _initScrollPosition());
                  return false;
                },
                child: Stack(
                  children: [
                    // Subtle horizontal chart guides like clean minimalist reports.
                    Positioned.fill(
                      top: 26,
                      bottom: 24,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          4,
                          (_) => Container(
                            height: 1,
                            color: const Color(0xFFF3F4F6),
                          ),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      controller: _scrollCtrl,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(points.length, (i) {
                          final p = points[i];
                          final start = (i * 0.03).clamp(0.0, 0.35);
                          final local = ((rawT - start) / (1.0 - start))
                              .clamp(0.0, 1.0);
                          final t =
                              allowMotion ? barCurve.transform(local) : 1.0;
                          final inH = ((p.inwardCount / maxVal) * 88 * t)
                              .clamp(6.0, 88.0);
                          final outH = ((p.outwardCount / maxVal) * 88 * t)
                              .clamp(6.0, 88.0);
                          final isSelected = i == selectedIdx;
                          final total = p.inwardCount + p.outwardCount;

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _selectedIdx = i),
                            child: Container(
                              margin: EdgeInsets.only(
                                left: 2,
                                right: i < points.length - 1 ? 10 : 2,
                              ),
                              padding: const EdgeInsets.fromLTRB(7, 4, 7, 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFF4EC)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height: 22,
                                    child: isSelected
                                        ? Center(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEA580C),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$total',
                                                style: AppTypography.badge
                                                    .copyWith(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    height: 90,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Stack(
                                          alignment: Alignment.bottomCenter,
                                          children: [
                                            Container(
                                              width: 7,
                                              height: 88,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF3F4F6),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                            Container(
                                              width: 7,
                                              height: inH,
                                              decoration: BoxDecoration(
                                                gradient: isSelected
                                                    ? const LinearGradient(
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                        colors: [
                                                          Color(0xFFFF8C3A),
                                                          Color(0xFFEA580C),
                                                        ],
                                                      )
                                                    : null,
                                                color: isSelected
                                                    ? null
                                                    : const Color(0xFFF8CBAE),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 4),
                                        Stack(
                                          alignment: Alignment.bottomCenter,
                                          children: [
                                            Container(
                                              width: 7,
                                              height: 88,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF3F4F6),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                            Container(
                                              width: 7,
                                              height: outH,
                                              decoration: BoxDecoration(
                                                gradient: isSelected
                                                    ? const LinearGradient(
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                        colors: [
                                                          Color(0xFF38BDF8),
                                                          Color(0xFF0284C7),
                                                        ],
                                                      )
                                                    : null,
                                                color: isSelected
                                                    ? null
                                                    : const Color(0xFFBAE6FD),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _shortDayLabel(p),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.badge.copyWith(
                                      fontSize: 10,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.homeInk
                                          : AppColors.homeMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (_canScroll) ...[
            const SizedBox(height: 10),
            Row(
              children: const [
                _LegendDot(color: Color(0xFFEA580C), label: 'Inward'),
                SizedBox(width: 14),
                _LegendDot(color: Color(0xFF0284C7), label: 'Outward'),
              ],
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          const SizedBox(height: 10),
          _ChartSummaryRow(
            label: displayDate,
            value:
                '${selectedPoint.inwardCount} in · ${selectedPoint.outwardCount} out',
            highlight: true,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          ),
          _ChartSummaryRow(
            label: 'Highest',
            value: '$highestTotal entries',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          ),
          _ChartSummaryRow(
            label: 'Average',
            value: '${avgTotal.toStringAsFixed(1)} / day',
          ),
        ],
      ),
    );
  }
}

class _ChartSummaryRow extends StatelessWidget {
  const _ChartSummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.meta.copyWith(
              fontSize: 12,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
              color: highlight ? AppColors.homeOrange : AppColors.homeMuted,
            ),
          ),
        ),
        Text(
          value,
          style: AppTypography.cardTitle.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.homeInk,
          ),
        ),
      ],
    );
  }
}

class _ChartScrollArrowButton extends StatelessWidget {
  const _ChartScrollArrowButton({
    super.key,
    required this.glyph,
    required this.enabled,
    required this.tooltip,
    required this.onPressed,
  });

  final LucideGlyph glyph;
  final bool enabled;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        onPressed: enabled ? onPressed : null,
        icon: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: enabled ? AppColors.homeSoftSurface : Colors.transparent,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: AppLucideIcon(
            glyph,
            size: 16,
            color: enabled
                ? AppColors.homeInk
                : AppColors.homeMuted.withValues(alpha: 0.35),
          ),
        ),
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
      color: AppColors.homeOrangeTint,
      radius: 18,
      boxShadow: const [],
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.homeCanvas,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const AppLucideIcon(
              LucideGlyph.alertTriangle,
              size: 17,
              color: AppColors.homeOrangeStrong,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pendingCount pending · $partialCount partial inwards',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 12.5,
                    color: AppColors.homeInk,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Available for outward dispatch',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta.copyWith(
                    color: AppColors.homeMuted,
                  ),
                ),
              ],
            ),
          ),
          const AppLucideIcon(
            LucideGlyph.chevronRight,
            size: 18,
            color: AppColors.homeOrangeStrong,
          ),
        ],
      ),
    );
  }
}

class _InventoryAlertBanner extends StatelessWidget {
  const _InventoryAlertBanner({
    required this.alerts,
    this.onTap,
  });

  final List<InventoryAlertItem> alerts;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final names = alerts.take(3).map((e) => e.name).join(', ');
    return WarehouseCard(
      onTap: onTap,
      color: AppColors.criticalTint,
      radius: 18,
      boxShadow: const [],
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const AppLucideIcon(
              LucideGlyph.warehouse,
              size: 17,
              color: AppColors.critical,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${alerts.length} low / zero stock PI item${alerts.length == 1 ? '' : 's'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 12.5,
                    color: AppColors.critical,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  names,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta.copyWith(
                    color: AppColors.homeMuted,
                  ),
                ),
              ],
            ),
          ),
          const AppLucideIcon(
            LucideGlyph.chevronRight,
            size: 18,
            color: AppColors.critical,
          ),
        ],
      ),
    );
  }
}

class _PiMonthlyChartCard extends StatefulWidget {
  const _PiMonthlyChartCard({
    required this.points,
    this.onTapOpenPi,
  });

  final List<PiMonthlyPoint> points;
  final VoidCallback? onTapOpenPi;

  @override
  State<_PiMonthlyChartCard> createState() => _PiMonthlyChartCardState();
}

class _PiMonthlyChartCardState extends State<_PiMonthlyChartCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;
  int? _selectedIdx;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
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
    final points = widget.points;
    final allowMotion = AppMotion.enabled(context);
    final selectedIdx = _selectedIdx != null && _selectedIdx! < points.length
        ? _selectedIdx!
        : points.length - 1;
    final sel = points[selectedIdx];
    final maxTotal = points
        .map((p) => p.grandTotal)
        .fold<double>(1.0, (a, b) => b > a ? b : a);
    final sumGrand = points.fold<double>(0.0, (acc, p) => acc + p.grandTotal);
    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Purchase (PI) · 6 Months',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: widget.onTapOpenPi,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.homeOrangeTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '₹${sumGrand.toStringAsFixed(0)}',
                    style: AppTypography.badge.copyWith(
                      color: AppColors.homeOrangeStrong,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.homeSoftSurface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  sel.label,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeOrangeStrong,
                  ),
                ),
                Text(
                  'Total: ₹${sel.grandTotal.toStringAsFixed(0)}',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.homeInk,
                  ),
                ),
                Text(
                  'GST: ₹${sel.gstAmount.toStringAsFixed(0)}',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.homeMuted,
                  ),
                ),
                Text(
                  '${sel.count} PI',
                  style: AppTypography.badge.copyWith(
                    fontSize: 11,
                    color: AppColors.homeMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final rawT = allowMotion ? _ctrl.value : 1.0;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(points.length, (i) {
                  final p = points[i];
                  final start = (i * 0.06).clamp(0.0, 0.35);
                  final local =
                      ((rawT - start) / (1.0 - start)).clamp(0.0, 1.0);
                  final t = allowMotion ? barCurve.transform(local) : 1.0;
                  final totalH =
                      ((p.grandTotal / maxTotal) * 80 * t).clamp(6.0, 80.0);
                  final gstRatio = p.grandTotal > 0
                      ? (p.gstAmount / p.grandTotal).clamp(0.0, 1.0)
                      : 0.0;
                  final gstH = (totalH * gstRatio).clamp(0.0, totalH);
                  final subH = (totalH - gstH).clamp(0.0, totalH);
                  final isSel = i == selectedIdx;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selectedIdx = i),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                        decoration: BoxDecoration(
                          color: isSel
                              ? AppColors.homeOrangeTint
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 88,
                              child: Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  Container(
                                    width: 14,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF2F3F6),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (gstH > 0)
                                          Container(
                                            width: 14,
                                            height: gstH,
                                            color: isSel
                                                ? AppColors.homeOrange
                                                : const Color(0xFFF8CBAE),
                                          ),
                                        Container(
                                          width: 14,
                                          height: subH > 0 ? subH : 4,
                                          color: isSel
                                              ? const Color(0xFF2563EB)
                                              : const Color(0xFFBFDBFE),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p.label.length > 6
                                  ? p.label.substring(p.label.length - 6)
                                  : p.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.badge.copyWith(
                                fontSize: 10,
                                fontWeight:
                                    isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel
                                    ? AppColors.homeInk
                                    : AppColors.homeMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              _LegendDot(color: Color(0xFF2563EB), label: 'Base / Non-GST'),
              SizedBox(width: 14),
              _LegendDot(color: Color(0xFFEA580C), label: 'GST'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StockBalanceCard extends StatelessWidget {
  const _StockBalanceCard({
    required this.summary,
    this.onTapItem,
  });

  final DashboardSummary summary;
  final ValueChanged<StockBalanceItem>? onTapItem;

  @override
  Widget build(BuildContext context) {
    final items = summary.stockBalance;
    final maxScore = items.isEmpty
        ? 1.0
        : items
            .map((e) => e.remainingPcs.toDouble() + e.remainingKg)
            .reduce((a, b) => a > b ? a : b)
            .clamp(1.0, double.infinity);

    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Stock balance',
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
              ),
              Text(
                '${summary.kpis.totalItems} items',
                style: AppTypography.meta.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.homeOrangeStrong,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Text('No remaining stock yet.', style: AppTypography.meta)
          else
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFF1F2F4),
                  ),
                ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTapItem != null ? () => onTapItem!(items[i]) : null,
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: i == 0
                            ? AppColors.homeOrangeTint
                            : AppColors.homeSoftSurface,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppLucideIcon(
                        LucideGlyph.package,
                        size: 16,
                        color: i == 0
                            ? AppColors.homeOrangeStrong
                            : AppColors.homeInk,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  items[i].itemName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.cardTitle.copyWith(
                                    fontSize: 12.5,
                                    color: AppColors.homeInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${items[i].remainingPcs}p · ${items[i].remainingKg.toStringAsFixed(1)}kg',
                                style: AppTypography.meta.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.homeInk,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: AppMotion.enabled(context) ? 0.0 : 1.0,
                                end: 1.0,
                              ),
                              duration: AppMotion.enabled(context)
                                  ? Duration(milliseconds: 700 + i * 80)
                                  : Duration.zero,
                              curve: Curves.easeOutCubic,
                              builder: (context, t, _) {
                                return LinearProgressIndicator(
                                  value: (((items[i].remainingPcs +
                                              items[i].remainingKg) /
                                          maxScore)
                                      .clamp(0.0, 1.0)) *
                                      t,
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFFF1F2F4),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    i == 0
                                        ? AppColors.homeOrange
                                        : i == 1
                                            ? const Color(0xFFFFB07F)
                                            : AppColors.homeOrangeBarMuted,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _AllItemsActivityCard extends StatelessWidget {
  const _AllItemsActivityCard({
    required this.items,
    required this.onTapItem,
  });

  final List<DashboardItemSummary> items;
  final ValueChanged<DashboardItemSummary> onTapItem;

  @override
  Widget build(BuildContext context) {
    final visible = items.take(8).toList();
    return WarehouseCard(
      color: AppColors.homeCard,
      boxShadow: _kHomeCardShadow,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Item Activity',
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
              ),
              Text(
                '${items.length} items',
                style: AppTypography.meta.copyWith(
                  fontSize: 11.5,
                  color: AppColors.homeMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF1F2F4),
                ),
              ),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onTapItem(visible[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: AppColors.homeSoftSurface,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const AppLucideIcon(
                        LucideGlyph.package2,
                        size: 16,
                        color: AppColors.homeOrangeStrong,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visible[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.cardTitle.copyWith(
                              fontSize: 12.5,
                              color: AppColors.homeInk,
                            ),
                          ),
                          Text(
                            visible[i].itemType.toUpperCase(),
                            style: AppTypography.meta.copyWith(
                              fontSize: 10,
                              color: AppColors.homeMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _MiniMetricPill(
                      label: 'IN ${visible[i].inwardCount}',
                      bg: AppColors.homeOrangeTint,
                      fg: AppColors.homeOrangeStrong,
                    ),
                    const SizedBox(width: 4),
                    _MiniMetricPill(
                      label: 'OUT ${visible[i].outwardCount}',
                      bg: AppColors.homeSoftSurface,
                      fg: AppColors.homeInk,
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

class _MiniMetricPill extends StatelessWidget {
  const _MiniMetricPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.badge.copyWith(
          fontSize: 10,
          color: fg,
        ),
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
    return SizedBox(
      width: double.infinity,
      child: WarehouseCard(
        color: AppColors.homeCard,
        boxShadow: _kHomeCardShadow,
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.homeOrangeTint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: const AppLucideIcon(
                    LucideGlyph.arrowDownToLine,
                    size: 17,
                    color: AppColors.homeOrangeStrong,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Recent inwards',
                    style: AppTypography.sectionTitle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeInk,
                    ),
                  ),
                ),
                Text(
                  '${recentInwards.length} entries',
                  style: AppTypography.meta.copyWith(
                    fontSize: 11.5,
                    color: AppColors.homeMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (recentInwards.isEmpty)
              Text('No recent inward entries.', style: AppTypography.meta)
            else
              for (var i = 0; i < recentInwards.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFF1F2F4),
                    ),
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onTapItem(recentInwards[i]),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _tintForStatus(recentInwards[i].status),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: AppLucideIcon(
                          LucideGlyph.arrowDownLeft,
                          size: 17,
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.cardTitle.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.homeInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              recentInwards[i].customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.meta.copyWith(
                                color: AppColors.homeMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatDisplayDate(recentInwards[i].entryDate),
                            style: AppTypography.meta.copyWith(
                              fontSize: 10.5,
                              color: AppColors.homeMuted,
                            ),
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
      ),
    );
  }

  static Color _tintForStatus(String s) => switch (s.toLowerCase()) {
        'completed' => AppColors.successTint,
        'partial' => AppColors.infoTint,
        _ => AppColors.homeOrangeTint,
      };

  static Color _colorForStatus(String s) => switch (s.toLowerCase()) {
        'completed' => AppColors.success,
        'partial' => AppColors.info,
        _ => AppColors.homeOrangeStrong,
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
          style: AppTypography.meta.copyWith(
            fontSize: 11,
            color: AppColors.homeMuted,
          ),
        ),
      ],
    );
  }
}

class _HomeAnimatedBody extends StatefulWidget {
  const _HomeAnimatedBody({required this.children});

  final List<Widget> children;

  @override
  State<_HomeAnimatedBody> createState() => _HomeAnimatedBodyState();
}

class _HomeAnimatedBodyState extends State<_HomeAnimatedBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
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
    if (!allowMotion) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.children,
      );
    }

    var sectionIndex = 0;
    final animatedChildren = widget.children.map((child) {
      if (child is SizedBox) return child;
      final idx = sectionIndex++;
      final start = (idx * 0.06).clamp(0.0, 0.45);
      final end = (start + 0.55).clamp(0.0, 1.0);
      final curve = Interval(start, end, curve: Curves.easeOutCubic);

      return AnimatedBuilder(
        animation: _ctrl,
        builder: (context, inner) {
          final t = curve.transform(_ctrl.value);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 16 * (1.0 - t)),
              child: inner,
            ),
          );
        },
        child: child,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: animatedChildren,
    );
  }
}

class _NotificationAvatarRow extends StatelessWidget {
  const _NotificationAvatarRow({
    required this.icon,
    required this.avatarBg,
    required this.avatarFg,
    required this.title,
    required this.count,
    this.onTap,
  });

  final LucideGlyph icon;
  final Color avatarBg;
  final Color avatarFg;
  final String title;
  final String count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A111827),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: avatarBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppLucideIcon(icon, size: 19, color: avatarFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.cardTitle.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.homeInk,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: avatarBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                count,
                style: AppTypography.badge.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: avatarFg,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const AppLucideIcon(
                LucideGlyph.chevronRight,
                size: 16,
                color: AppColors.homeMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
