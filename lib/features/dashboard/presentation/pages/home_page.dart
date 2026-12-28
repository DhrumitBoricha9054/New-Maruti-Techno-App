import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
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
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';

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
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final topInset = MediaQuery.paddingOf(context).top;

        return Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppColors.appBarGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(AppSpacing.appBarRadius),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                topInset + 16,
                20,
                18,
              ),
              child: _HeaderRow(
                session: session,
                soundService: soundService,
                onNavigatePageKey: onNavigatePageKey,
                onOpenCustomers: onOpenCustomers,
                onOpenUsers: onOpenUsers,
                onOpenPi: onOpenPi,
                onOpenInventory: onOpenInventory,
                onOpenEmployees: onOpenEmployees,
                onOpenReports: onOpenReports,
                onOpenHistory: onOpenHistory,
              ),
            ),
            Expanded(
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
                    14,
                    AppSpacing.lg,
                    20,
                  ),
                  children: [
                    _buildBody(context, state),
                  ],
                ),
              ),
            ),
          ],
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
        if (session.hasAccess(PageAccessKey.employees)) ...[
          _EmployeesTodayCard(
            employeesToday: summary.employeesToday,
            onTap: onOpenEmployees,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (summary.dailyActivity.isNotEmpty) ...[
          _DailyActivityChartCard(points: summary.dailyActivity),
          const SizedBox(height: AppSpacing.md),
        ],
        _InwardBreakdownCard(kpis: kpis),
        if (summary.piMonthly.isNotEmpty &&
            session.hasAccess(PageAccessKey.pi)) ...[
          const SizedBox(height: AppSpacing.md),
          _PiMonthlyChartCard(
            points: summary.piMonthly,
            onTapOpenPi: onOpenPi,
          ),
        ],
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
        if (summary.inventoryAlerts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _InventoryAlertBanner(
            alerts: summary.inventoryAlerts,
            onTap: (session.hasAccess(PageAccessKey.inventory) ||
                    session.hasAccess(PageAccessKey.outward))
                ? onOpenInventory
                : null,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _StockBalanceCard(
          summary: summary,
          onTapItem: (item) =>
              _showItemDrilldownSheet(context, item.itemId, item.itemName),
        ),
        if (summary.allItems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _AllItemsActivityCard(
            items: summary.allItems,
            onTapItem: (item) =>
                _showItemDrilldownSheet(context, item.id, item.name),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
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
      ],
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
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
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
                              '${row['entryDate'] ?? ''} · Qty ${row['qty'] ?? ''}',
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
                              '${row['entryDate'] ?? ''} · Qty ${row['qty'] ?? ''}',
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
                              '${row['entryDate'] ?? ''} · Qty ${row['qty'] ?? ''}',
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

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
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
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarehouseSheetHeader(
                    leading: Container(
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
                    title: session.fullName,
                    subtitle:
                        '@${session.username} · ${session.role.toUpperCase()}',
                    onClose: () => Navigator.of(sheetContext).maybePop(),
                  ),
                    if (session.hasAccess(PageAccessKey.customer) ||
                        session.hasAccess(PageAccessKey.pi) ||
                        session.hasAccess(PageAccessKey.inventory) ||
                        session.hasAccess(PageAccessKey.employees) ||
                        session.hasAccess(PageAccessKey.report) ||
                        session.isAdmin) ...[
                      const SizedBox(height: 16),
                      if (session.hasAccess(PageAccessKey.pi) &&
                          onOpenPi != null) ...[
                        _SheetNavTile(
                          icon: LucideGlyph.receipt,
                          title: 'Purchase (PI)',
                          subtitle: 'Supplier challans, GST & challan PDFs',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenPi!();
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      if ((session.hasAccess(PageAccessKey.inventory) ||
                              session.hasAccess(PageAccessKey.outward)) &&
                          onOpenInventory != null) ...[
                        _SheetNavTile(
                          icon: LucideGlyph.warehouse,
                          title: session.hasAccess(PageAccessKey.inventory)
                              ? 'Inventory & Stock History'
                              : 'Stock Deduct (-)',
                          subtitle: session.hasAccess(PageAccessKey.inventory)
                              ? 'Supplier stock levels & adjustments'
                              : 'Deduct plating stock & view FIFO batches',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenInventory!();
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (session.hasAccess(PageAccessKey.employees) &&
                          onOpenEmployees != null) ...[
                        _SheetNavTile(
                          icon: LucideGlyph.users,
                          title: 'Employees & Payroll',
                          subtitle: 'Attendance, Upad, settlements & PDF slips',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenEmployees!();
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (session.hasAccess(PageAccessKey.report) &&
                          onOpenReports != null) ...[
                        _SheetNavTile(
                          icon: LucideGlyph.barChart2,
                          title: 'Reports & Statements',
                          subtitle: 'Monthly, party, item & PI PDF reports',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenReports!();
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (session.hasAccess(PageAccessKey.customer))
                        _SheetNavTile(
                          icon: LucideGlyph.user,
                          title: 'Parties & Item Assignments',
                          subtitle: 'Manage customer & supplier parties',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenCustomers();
                          },
                        ),
                      if (session.isAdmin && onOpenHistory != null) ...[
                        const SizedBox(height: 8),
                        _SheetNavTile(
                          icon: LucideGlyph.history,
                          title: 'User Activity History',
                          subtitle: 'Audit logs across all modules',
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            onOpenHistory!();
                          },
                        ),
                      ],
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${kpis.totalItems} items · ${kpis.totalCustomers} cust. · ${kpis.totalSuppliers} supp.',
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
      (label: 'Pending', value: kpis.pendingInwards, color: AppColors.stockLow),
      (label: 'Partial', value: kpis.partialInwards, color: AppColors.info),
      (label: 'Done', value: kpis.completedInwards, color: AppColors.stockHealthy),
      (label: 'Outward', value: kpis.totalOutwards, color: AppColors.chartOutward),
      (label: 'Items', value: kpis.totalItems, color: AppColors.chartInward),
      (label: 'Clients', value: kpis.totalCustomers, color: AppColors.lightOrange),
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
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 8,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.badge.copyWith(
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
              size: 18,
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
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 12.5,
                    color: AppColors.critical,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  names,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta,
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
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onTapItem != null ? () => onTapItem!(items[i]) : null,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        items[i].itemName,
                        style: AppTypography.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: ((items[i].remainingPcs +
                                      items[i].remainingKg) /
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
    return SizedBox(
      width: double.infinity,
      child: WarehouseCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Recent inwards', style: AppTypography.sectionTitle),
                ),
                Text(
                  '${recentInwards.length} entries',
                  style: AppTypography.meta,
                ),
              ],
            ),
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
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.cardTitle
                                  .copyWith(fontSize: 12.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              recentInwards[i].customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.meta,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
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

class _EmployeesTodayCard extends StatelessWidget {
  const _EmployeesTodayCard({
    required this.employeesToday,
    this.onTap,
  });

  final EmployeesTodaySummary employeesToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final totalHoursText = employeesToday.totalHours
        .toStringAsFixed(employeesToday.totalHours % 1 == 0 ? 0 : 1);
    return WarehouseCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.infoTint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const AppLucideIcon(
              LucideGlyph.users,
              size: 18,
              color: AppColors.info,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Employees Today',
                  style: AppTypography.cardTitle.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  '${employeesToday.presentCount} present · ${employeesToday.absentCount} absent · ${totalHoursText}h worked',
                  style: AppTypography.meta,
                ),
              ],
            ),
          ),
          if (employeesToday.date.isNotEmpty)
            StatusPill(
              label: employeesToday.date,
              tone: StatusTone.info,
            ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const AppLucideIcon(
              LucideGlyph.chevronRight,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ],
      ),
    );
  }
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
      duration: const Duration(milliseconds: 900),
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
    if (nextCan != _canScroll ||
        nextStart != _atStart ||
        nextEnd != _atEnd) {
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
    final selectedIdx =
        _selectedIdx != null && _selectedIdx! < points.length
            ? _selectedIdx!
            : points.length - 1;
    final selectedPoint = points[selectedIdx];
    final maxVal = points
        .map((p) =>
            p.inwardCount > p.outwardCount ? p.inwardCount : p.outwardCount)
        .fold<int>(1, (a, b) => b > a ? b : a);
    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);
    final displayDate =
        selectedPoint.date.isNotEmpty ? selectedPoint.date : _shortDayLabel(selectedPoint);

    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Daily Activities', style: AppTypography.sectionTitle),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Last ${points.length}d',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.todayChartTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accentOrange.withValues(alpha: 0.24),
              ),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  displayDate,
                  style: AppTypography.cardTitle.copyWith(
                    fontSize: 12,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'Inward: ${selectedPoint.inwardCount}',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Outward: ${selectedPoint.outwardCount}',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                child: SingleChildScrollView(
                  controller: _scrollCtrl,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(points.length, (i) {
                      final p = points[i];
                      final start = (i * 0.03).clamp(0.0, 0.35);
                      final local =
                          ((rawT - start) / (1.0 - start)).clamp(0.0, 1.0);
                      final t = allowMotion ? barCurve.transform(local) : 1.0;
                      final inH =
                          ((p.inwardCount / maxVal) * 86 * t).clamp(4.0, 86.0);
                      final outH =
                          ((p.outwardCount / maxVal) * 86 * t).clamp(4.0, 86.0);
                      final isSelected = i == selectedIdx;

                      return GestureDetector(
                        onTap: () => setState(() => _selectedIdx = i),
                        child: Container(
                          margin: EdgeInsets.only(
                            left: 3,
                            right: i < points.length - 1 ? 7 : 3,
                            top: 2,
                            bottom: 2,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.todayChartTint
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: isSelected
                                ? Border.all(
                                    color: AppColors.accentOrange
                                        .withValues(alpha: 0.40),
                                  )
                                : null,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: 88,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      width: 10,
                                      height: inH,
                                      decoration: BoxDecoration(
                                        color: AppColors.chartInward,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Container(
                                      width: 10,
                                      height: outH,
                                      decoration: BoxDecoration(
                                        color: AppColors.chartOutward,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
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
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: const [
                    _LegendDot(
                      color: AppColors.chartInward,
                      label: 'Inward',
                    ),
                    _LegendDot(
                      color: AppColors.chartOutward,
                      label: 'Outward',
                    ),
                  ],
                ),
              ),
              if (_canScroll) ...[
                _ChartScrollArrowButton(
                  key: const ValueKey('daily-chart-left-arrow'),
                  glyph: LucideGlyph.chevronLeft,
                  enabled: !_atStart,
                  tooltip: 'Older days',
                  onPressed: () => _scrollBy(-140),
                ),
                const SizedBox(width: 6),
                _ChartScrollArrowButton(
                  key: const ValueKey('daily-chart-right-arrow'),
                  glyph: LucideGlyph.chevronRight,
                  enabled: !_atEnd,
                  tooltip: 'Newer days',
                  onPressed: () => _scrollBy(140),
                ),
              ],
            ],
          ),
        ],
      ),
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
      width: 40,
      height: 40,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        onPressed: enabled ? onPressed : null,
        icon: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: enabled ? AppColors.primaryTint : AppColors.surfaceMuted,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: AppLucideIcon(
            glyph,
            size: 16,
            color: enabled ? AppColors.primary : AppColors.textTertiary,
          ),
        ),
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
    final points = widget.points;
    final allowMotion = AppMotion.enabled(context);
    final selectedIdx =
        _selectedIdx != null && _selectedIdx! < points.length
            ? _selectedIdx!
            : points.length - 1;
    final sel = points[selectedIdx];
    final maxTotal = points
        .map((p) => p.grandTotal)
        .fold<double>(1.0, (a, b) => b > a ? b : a);
    final sumGrand =
        points.fold<double>(0.0, (acc, p) => acc + p.grandTotal);
    const barCurve = Cubic(0.2, 0.8, 0.2, 1.0);

    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Purchase (PI) · 6 Months',
                  style: AppTypography.sectionTitle,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: widget.onTapOpenPi,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '₹${sumGrand.toStringAsFixed(0)}',
                    style: AppTypography.badge.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.todayChartTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accentOrange.withValues(alpha: 0.24),
              ),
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
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'Total: ₹${sel.grandTotal.toStringAsFixed(0)}',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'GST: ₹${sel.gstAmount.toStringAsFixed(0)}',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${sel.count} PI',
                  style: AppTypography.badge.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final rawT = allowMotion ? _ctrl.value : 1.0;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  children: List.generate(points.length, (i) {
                    final p = points[i];
                    final start = (i * 0.06).clamp(0.0, 0.35);
                    final local =
                        ((rawT - start) / (1.0 - start)).clamp(0.0, 1.0);
                    final t = allowMotion ? barCurve.transform(local) : 1.0;
                    final totalH =
                        ((p.grandTotal / maxTotal) * 84 * t).clamp(4.0, 84.0);
                    final gstRatio = p.grandTotal > 0
                        ? (p.gstAmount / p.grandTotal).clamp(0.0, 1.0)
                        : 0.0;
                    final gstH = (totalH * gstRatio).clamp(0.0, totalH);
                    final subH = (totalH - gstH).clamp(0.0, totalH);
                    final isSel = i == selectedIdx;

                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedIdx = i),
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 2,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSel
                                ? AppColors.todayChartTint
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: isSel
                                ? Border.all(
                                    color: AppColors.accentOrange
                                        .withValues(alpha: 0.40),
                                  )
                                : null,
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                height: 86,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (gstH > 0)
                                          Container(
                                            width: 14,
                                            height: gstH,
                                            color: AppColors.accentOrange,
                                          ),
                                        Container(
                                          width: 14,
                                          height: subH > 0 ? subH : 4,
                                          color: AppColors.info,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                p.label.length > 5
                                    ? p.label.substring(p.label.length - 5)
                                    : p.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.badge.copyWith(
                                  fontSize: 10,
                                  fontWeight: isSel
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSel
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              _LegendDot(color: AppColors.info, label: 'Base / Non-GST'),
              SizedBox(width: 14),
              _LegendDot(color: AppColors.accentOrange, label: 'GST'),
            ],
          ),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Item Activity Drilldown',
                  style: AppTypography.sectionTitle,
                ),
              ),
              Text('${items.length} items', style: AppTypography.meta),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onTapItem(visible[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visible[i].name,
                            style: AppTypography.cardTitle.copyWith(
                              fontSize: 12.5,
                              color: AppColors.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            visible[i].itemType.toUpperCase(),
                            style: AppTypography.meta.copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      label: 'IN ${visible[i].inwardCount}',
                      tone: StatusTone.success,
                    ),
                    const SizedBox(width: 4),
                    StatusPill(
                      label: 'OUT ${visible[i].outwardCount}',
                      tone: StatusTone.info,
                    ),
                    const SizedBox(width: 4),
                    StatusPill(
                      label: 'PI ${visible[i].piCount}',
                      tone: StatusTone.warning,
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
        const SizedBox(width: 5),
        Text(label, style: AppTypography.meta),
      ],
    );
  }
}
