import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/sync_version_service.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/catalog/presentation/pages/catalog_page.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/customers/presentation/pages/customers_page.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/dashboard/presentation/pages/home_page.dart';
import 'package:flutter_application_1/features/employees/presentation/bloc/employees_bloc.dart';
import 'package:flutter_application_1/features/employees/presentation/pages/employees_page.dart';
import 'package:flutter_application_1/features/history/presentation/bloc/history_bloc.dart';
import 'package:flutter_application_1/features/history/presentation/pages/history_page.dart';
import 'package:flutter_application_1/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:flutter_application_1/features/inventory/presentation/pages/inventory_page.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';
import 'package:flutter_application_1/features/inward/presentation/pages/inward_page.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';
import 'package:flutter_application_1/features/outward/presentation/pages/outward_page.dart';
import 'package:flutter_application_1/features/pi/presentation/bloc/pi_bloc.dart';
import 'package:flutter_application_1/features/pi/presentation/pages/pi_page.dart';
import 'package:flutter_application_1/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:flutter_application_1/features/reports/presentation/pages/reports_page.dart';
import 'package:flutter_application_1/features/users/presentation/bloc/users_bloc.dart';
import 'package:flutter_application_1/features/users/presentation/pages/users_page.dart';

class WarehouseShellPage extends StatelessWidget {
  const WarehouseShellPage({super.key, required this.session});

  final UserSession session;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) {
            final bloc = sl<DashboardBloc>();
            if (session.hasAccess(PageAccessKey.dashboard)) {
              bloc.add(const DashboardLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<InwardBloc>();
            if (session.hasAccess(PageAccessKey.inward)) {
              bloc.add(const InwardReceiptsLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<OutwardBloc>();
            if (session.hasAccess(PageAccessKey.outward)) {
              bloc.add(const OutwardOrdersLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<CatalogBloc>();
            if (session.hasAccess(PageAccessKey.item) ||
                session.hasAccess(PageAccessKey.customer) ||
                session.hasAccess(PageAccessKey.pi) ||
                session.hasAccess(PageAccessKey.inward) ||
                session.hasAccess(PageAccessKey.outward)) {
              bloc.add(const CatalogItemsLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<CustomerBloc>();
            if (session.hasAccess(PageAccessKey.customer) ||
                session.hasAccess(PageAccessKey.inward) ||
                session.hasAccess(PageAccessKey.outward) ||
                session.hasAccess(PageAccessKey.pi) ||
                session.hasAccess(PageAccessKey.report)) {
              bloc.add(const CustomersLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<UsersBloc>();
            if (session.isAdmin) {
              bloc.add(const UsersLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<PiBloc>();
            if (session.hasAccess(PageAccessKey.pi)) {
              bloc.add(const PiLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<InventoryBloc>();
            if (session.hasAccess(PageAccessKey.inventory)) {
              bloc.add(const InventoryLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(
          create: (_) {
            final bloc = sl<EmployeesBloc>();
            if (session.hasAccess(PageAccessKey.employees)) {
              bloc.add(const EmployeesLoaded());
            }
            return bloc;
          },
        ),
        BlocProvider(create: (_) => sl<ReportsBloc>()),
        BlocProvider(create: (_) => sl<HistoryBloc>()),
      ],
      child: _WarehouseShellView(session: session),
    );
  }
}

class _NavTabSpec {
  const _NavTabSpec({
    required this.pageKey,
    required this.label,
    required this.icon,
    required this.actionLabel,
    required this.actionIcon,
  });

  final String pageKey;
  final String label;
  final LucideGlyph icon;
  final String actionLabel;
  final LucideGlyph actionIcon;
}

class _WarehouseShellView extends StatefulWidget {
  const _WarehouseShellView({required this.session});

  final UserSession session;

  @override
  State<_WarehouseShellView> createState() => _WarehouseShellViewState();
}

class _WarehouseShellViewState extends State<_WarehouseShellView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _currentIndex = 0;
  int _previousIndex = 0;
  bool _quickMenuOpen = false;
  late final AnimationController _quickMenuCtrl;
  Timer? _syncTimer;

  late final List<_NavTabSpec> _tabs = _buildAllowedTabs();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _quickMenuCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 200),
    );
    if (sl.isRegistered<SyncVersionService>()) {
      _syncTimer = Timer.periodic(
        const Duration(seconds: 18),
        (_) => _checkSyncVersions(),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkSyncVersions();
    }
  }

  Future<void> _checkSyncVersions() async {
    if (!mounted || !sl.isRegistered<SyncVersionService>()) return;
    try {
      final changed = await sl<SyncVersionService>().detectChangedModules();
      if (!mounted || changed.isEmpty) return;
      if (widget.session.hasAccess(PageAccessKey.dashboard) &&
          (changed.contains('inward') ||
              changed.contains('outward') ||
              changed.contains('item') ||
              changed.contains('customer') ||
              changed.contains('pi') ||
              changed.contains('employees'))) {
        context.read<DashboardBloc>().add(const DashboardLoaded());
      }
      if (changed.contains('inward') &&
          widget.session.hasAccess(PageAccessKey.inward)) {
        context.read<InwardBloc>().add(const InwardReceiptsLoaded());
      }
      if (changed.contains('outward') &&
          widget.session.hasAccess(PageAccessKey.outward)) {
        context.read<OutwardBloc>().add(const OutwardOrdersLoaded());
      }
      if (changed.contains('item') &&
          widget.session.hasAccess(PageAccessKey.item)) {
        context.read<CatalogBloc>().add(const CatalogItemsLoaded());
      }
      if (changed.contains('customer') &&
          widget.session.hasAccess(PageAccessKey.customer)) {
        context.read<CustomerBloc>().add(const CustomersLoaded());
      }
      if (changed.contains('pi') &&
          widget.session.hasAccess(PageAccessKey.pi)) {
        context.read<PiBloc>().add(const PiLoaded());
      }
      if (changed.contains('inventory') &&
          widget.session.hasAccess(PageAccessKey.inventory)) {
        context.read<InventoryBloc>().add(const InventoryLoaded());
      }
      if (changed.contains('employees') &&
          widget.session.hasAccess(PageAccessKey.employees)) {
        context.read<EmployeesBloc>().add(const EmployeesLoaded());
      }
    } catch (_) {
      // Background sync check is best-effort.
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _quickMenuCtrl.dispose();
    super.dispose();
  }

  void _setQuickMenuOpen(bool open) {
    if (_quickMenuOpen == open) return;
    setState(() => _quickMenuOpen = open);
    final motion = AppMotion.enabled(context);
    if (!motion) {
      _quickMenuCtrl.value = open ? 1.0 : 0.0;
    } else if (open) {
      _quickMenuCtrl.forward();
    } else {
      _quickMenuCtrl.reverse();
    }
  }

  List<_NavTabSpec> _buildAllowedTabs() {
    const allTabs = [
      _NavTabSpec(
        pageKey: PageAccessKey.dashboard,
        label: 'Home',
        icon: LucideGlyph.home,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.inward,
        label: 'Inward',
        icon: LucideGlyph.arrowDownToLine,
        actionLabel: 'Receive',
        actionIcon: LucideGlyph.packagePlus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.outward,
        label: 'Outward',
        icon: LucideGlyph.truck,
        actionLabel: 'Dispatch',
        actionIcon: LucideGlyph.truck,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.item,
        label: 'Items',
        icon: LucideGlyph.boxes,
        actionLabel: 'Add Item',
        actionIcon: LucideGlyph.plus,
      ),
    ];

    final allowed = allTabs
        .where((t) => widget.session.hasAccess(t.pageKey))
        .toList();
    return allowed.isEmpty ? [allTabs.first] : allowed;
  }

  void _selectTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    if (_currentIndex == index && !_quickMenuOpen) return;
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = index;
    });
    _setQuickMenuOpen(false);
  }

  void _selectPageKey(String pageKey) {
    final idx = _tabs.indexWhere((t) => t.pageKey == pageKey);
    if (idx != -1) _selectTab(idx);
  }

  void _refreshDashboard() {
    if (widget.session.hasAccess(PageAccessKey.dashboard)) {
      context.read<DashboardBloc>().add(const DashboardLoaded());
    }
    if (widget.session.hasAccess(PageAccessKey.inward)) {
      context.read<InwardBloc>().add(const InwardReceiptsLoaded());
    }
  }

  void _openCustomersPage() {
    _setQuickMenuOpen(false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<CustomerBloc>()),
            BlocProvider.value(value: context.read<CatalogBloc>()),
          ],
          child: CustomersPage(onDataMutated: _refreshDashboard),
        ),
      ),
    );
  }

  void _openUsersPage() {
    if (!widget.session.isAdmin) return;
    _setQuickMenuOpen(false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<UsersBloc>(),
          child: const UsersPage(),
        ),
      ),
    );
  }

  void _openPiPage() {
    if (!widget.session.hasAccess(PageAccessKey.pi)) return;
    _setQuickMenuOpen(false);
    context.read<PiBloc>().add(const PiLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<PiBloc>()),
            BlocProvider.value(value: context.read<CustomerBloc>()),
            BlocProvider.value(value: context.read<CatalogBloc>()),
          ],
          child: PiPage(onDataMutated: _refreshDashboard),
        ),
      ),
    );
  }

  void _openInventoryPage() {
    if (!widget.session.hasAccess(PageAccessKey.inventory) &&
        !widget.session.hasAccess(PageAccessKey.outward)) {
      return;
    }
    _setQuickMenuOpen(false);
    context.read<InventoryBloc>().add(const InventoryLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<InventoryBloc>(),
          child: InventoryPage(onDataMutated: _refreshDashboard),
        ),
      ),
    );
  }

  void _openEmployeesPage() {
    if (!widget.session.hasAccess(PageAccessKey.employees)) return;
    _setQuickMenuOpen(false);
    context.read<EmployeesBloc>().add(const EmployeesLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<EmployeesBloc>(),
          child: const EmployeesPage(),
        ),
      ),
    );
  }

  void _openReportsPage() {
    if (!widget.session.hasAccess(PageAccessKey.report)) return;
    _setQuickMenuOpen(false);
    context.read<ReportsBloc>().add(const ReportsLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<ReportsBloc>()),
            BlocProvider.value(value: context.read<CustomerBloc>()),
          ],
          child: const ReportsPage(),
        ),
      ),
    );
  }

  void _openHistoryPage() {
    if (!widget.session.isAdmin) return;
    _setQuickMenuOpen(false);
    context.read<HistoryBloc>().add(const HistoryLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<HistoryBloc>(),
          child: const HistoryPage(),
        ),
      ),
    );
  }

  void _handleFabPressed() {
    final activeKey = _tabs[_currentIndex].pageKey;
    switch (activeKey) {
      case PageAccessKey.dashboard:
        _setQuickMenuOpen(!_quickMenuOpen);
      case PageAccessKey.inward:
        showReceiveReceiptSheet(context);
      case PageAccessKey.outward:
        showCreateDispatchSheet(context);
      case PageAccessKey.item:
        showAddSkuSheet(context);
    }
  }

  List<_QuickActionSpec> _buildQuickActions() {
    return <_QuickActionSpec>[
      if (widget.session.hasAccess(PageAccessKey.item))
        _QuickActionSpec(
          icon: LucideGlyph.packagePlus,
          label: 'Add Item',
          avatarBg: AppColors.primaryTint,
          avatarFg: AppColors.primary,
          onTap: () {
            _selectPageKey(PageAccessKey.item);
            showAddSkuSheet(context);
          },
        ),
      if (widget.session.hasAccess(PageAccessKey.outward))
        _QuickActionSpec(
          icon: LucideGlyph.truck,
          label: 'Dispatch',
          avatarBg: AppColors.infoTint,
          avatarFg: AppColors.info,
          onTap: () {
            _selectPageKey(PageAccessKey.outward);
            showCreateDispatchSheet(context);
          },
        ),
      if (widget.session.hasAccess(PageAccessKey.inward))
        _QuickActionSpec(
          icon: LucideGlyph.arrowDownToLine,
          label: 'Receive stock',
          avatarBg: AppColors.successTint,
          avatarFg: AppColors.success,
          onTap: () {
            _selectPageKey(PageAccessKey.inward);
            showReceiveReceiptSheet(context);
          },
        ),
      if (widget.session.hasAccess(PageAccessKey.customer))
        _QuickActionSpec(
          icon: LucideGlyph.user,
          label: 'Parties',
          avatarBg: AppColors.warningTint,
          avatarFg: AppColors.warning,
          onTap: _openCustomersPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.pi))
        _QuickActionSpec(
          icon: LucideGlyph.receipt,
          label: 'Purchase (PI)',
          avatarBg: AppColors.primaryTint,
          avatarFg: AppColors.primary,
          onTap: _openPiPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.inventory) ||
          widget.session.hasAccess(PageAccessKey.outward))
        _QuickActionSpec(
          icon: LucideGlyph.warehouse,
          label: widget.session.hasAccess(PageAccessKey.inventory)
              ? 'Inventory'
              : 'Stock (-)',
          avatarBg: AppColors.successTint,
          avatarFg: AppColors.success,
          onTap: _openInventoryPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.employees))
        _QuickActionSpec(
          icon: LucideGlyph.users,
          label: 'Employees',
          avatarBg: AppColors.infoTint,
          avatarFg: AppColors.info,
          onTap: _openEmployeesPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.report))
        _QuickActionSpec(
          icon: LucideGlyph.barChart2,
          label: 'Reports',
          avatarBg: AppColors.warningTint,
          avatarFg: AppColors.warning,
          onTap: _openReportsPage,
        ),
      if (widget.session.isAdmin)
        _QuickActionSpec(
          icon: LucideGlyph.history,
          label: 'Activity History',
          avatarBg: AppColors.divider,
          avatarFg: AppColors.textPrimary,
          onTap: _openHistoryPage,
        ),
      if (widget.session.isAdmin)
        _QuickActionSpec(
          icon: LucideGlyph.shieldCheck,
          label: 'Users & RBAC',
          avatarBg: AppColors.textPrimary,
          avatarFg: Colors.white,
          onTap: _openUsersPage,
        ),
    ];
  }

  Widget _buildPageForSpec(_NavTabSpec spec) {
    return switch (spec.pageKey) {
      PageAccessKey.dashboard => HomePage(
          session: widget.session,
          soundService: sl<SoundEffectService>(),
          onNavigatePageKey: _selectPageKey,
          onOpenCustomers: _openCustomersPage,
          onOpenUsers: _openUsersPage,
          onOpenPi: _openPiPage,
          onOpenInventory: _openInventoryPage,
          onOpenEmployees: _openEmployeesPage,
          onOpenReports: _openReportsPage,
          onOpenHistory: _openHistoryPage,
        ),
      PageAccessKey.inward => InwardPage(
          hubName: widget.session.hubName,
          onDataMutated: _refreshDashboard,
        ),
      PageAccessKey.outward => OutwardPage(
          hubName: widget.session.hubName,
          onDataMutated: _refreshDashboard,
        ),
      _ => CatalogPage(
          hubName: widget.session.hubName,
          onDataMutated: _refreshDashboard,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = _tabs[_currentIndex];
    final slideForward = _currentIndex >= _previousIndex;
    final motion = AppMotion.enabled(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          top: false,
          bottom: true,
          maintainBottomViewPadding: true,
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: ClipRect(
                      child: AnimatedSwitcher(
                        duration: motion
                            ? const Duration(milliseconds: 260)
                            : Duration.zero,
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          if (!motion) return child;
                          final isIncoming =
                              child.key == ValueKey(activeTab.pageKey);
                          final beginOffset = isIncoming
                              ? Offset(slideForward ? 0.05 : -0.05, 0)
                              : Offset(slideForward ? -0.04 : 0.04, 0);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: beginOffset,
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(activeTab.pageKey),
                          child: _buildPageForSpec(activeTab),
                        ),
                      ),
                    ),
                  ),
                  // Reserves the floating bar height inside SafeArea so page
                  // content never sits underneath the bottom nav or action button.
                  const SizedBox(height: 88),
                ],
              ),

              AnimatedBuilder(
                animation: _quickMenuCtrl,
                builder: (context, _) {
                  if (!_quickMenuOpen && _quickMenuCtrl.isDismissed) {
                    return const SizedBox.shrink();
                  }

                  final t = _quickMenuCtrl.value;
                  final backdropT = Curves.easeOut.transform(t);
                  final sigma = 10.0 * backdropT;
                  final actions = _buildQuickActions();

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _setQuickMenuOpen(false),
                          child: ClipRect(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: sigma,
                                sigmaY: sigma,
                              ),
                              child: ColoredBox(
                                color: AppColors.darkBase.withValues(
                                  alpha: 0.44 * backdropT,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 32,
                        bottom: 92,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.sizeOf(context).height - 150,
                          ),
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: List.generate(actions.length, (i) {
                            final action = actions[i];
                            final reverseIdx = (actions.length - 1) - i;
                            final start =
                                (reverseIdx * 0.06).clamp(0.0, 0.28);
                            final end = (start + 0.72).clamp(0.0, 1.0);
                            final itemT = Interval(
                              start,
                              end,
                              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                            ).transform(t);

                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: i < actions.length - 1 ? 12 : 0,
                              ),
                              child: Opacity(
                                opacity: itemT.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(0, 18 * (1.0 - itemT)),
                                  child: Transform.scale(
                                    alignment: Alignment.centerRight,
                                    scale: 0.88 + 0.12 * itemT,
                                    child: _QuickMenuCircleItem(spec: action),
                                  ),
                                ),
                              ),
                            );
                              }),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),

              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: _SlidingFloatingNavPill(
                        tabs: _tabs,
                        currentIndex: _currentIndex,
                        onSelected: _selectTab,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ContextualActionOval(
                      tab: activeTab,
                      isMenuOpen: _quickMenuOpen,
                      onPressed: _handleFabPressed,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionSpec {
  const _QuickActionSpec({
    required this.icon,
    required this.label,
    required this.avatarBg,
    required this.avatarFg,
    required this.onTap,
  });

  final LucideGlyph icon;
  final String label;
  final Color avatarBg;
  final Color avatarFg;
  final VoidCallback onTap;
}

class _QuickMenuCircleItem extends StatefulWidget {
  const _QuickMenuCircleItem({required this.spec});

  final _QuickActionSpec spec;

  @override
  State<_QuickMenuCircleItem> createState() => _QuickMenuCircleItemState();
}

class _QuickMenuCircleItemState extends State<_QuickMenuCircleItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.spec.onTap,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.95 : 1.0,
        duration: motion ? const Duration(milliseconds: 120) : Duration.zero,
        curve: Curves.easeOut,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                widget.spec.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.button.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: widget.spec.avatarBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.92),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: AppLucideIcon(
                widget.spec.icon,
                size: 20,
                color: widget.spec.avatarFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlidingFloatingNavPill extends StatelessWidget {
  const _SlidingFloatingNavPill({
    required this.tabs,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<_NavTabSpec> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / tabs.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration:
                    motion ? const Duration(milliseconds: 280) : Duration.zero,
                curve: Curves.easeOutCubic,
                left: currentIndex * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
              Row(
                children: List.generate(tabs.length, (index) {
                  final item = tabs[index];
                  final active = index == currentIndex;
                  final fgColor =
                      active ? AppColors.primary : AppColors.textSecondary;

                  return Expanded(
                    child: GestureDetector(
                      key: ValueKey('nav-${item.label.toLowerCase()}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(index),
                      child: SizedBox(
                        height: 52,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppLucideIcon(item.icon, size: 20, color: fgColor),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              maxLines: 1,
                              style: AppTypography.meta.copyWith(
                                fontSize: 11,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: fgColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ContextualActionOval extends StatefulWidget {
  const _ContextualActionOval({
    required this.tab,
    required this.isMenuOpen,
    required this.onPressed,
  });

  final _NavTabSpec tab;
  final bool isMenuOpen;
  final VoidCallback onPressed;

  @override
  State<_ContextualActionOval> createState() => _ContextualActionOvalState();
}

class _ContextualActionOvalState extends State<_ContextualActionOval> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);
    final isHome = widget.tab.pageKey == PageAccessKey.dashboard;
    final label = (isHome && widget.isMenuOpen) ? 'Close' : widget.tab.actionLabel;
    final icon = (isHome && widget.isMenuOpen)
        ? LucideGlyph.x
        : widget.tab.actionIcon;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: (_pressed && motion) ? 0.96 : 1.0,
        duration: motion ? const Duration(milliseconds: 140) : Duration.zero,
        child: Container(
          width: 80,
          height: 64,
          decoration: BoxDecoration(
            gradient: AppColors.orangeButtonGradient,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: AppColors.buttonGradientEnd.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration:
                    motion ? const Duration(milliseconds: 220) : Duration.zero,
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => RotationTransition(
                  turns: Tween<double>(begin: 0.75, end: 1.0).animate(animation),
                  child: FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                ),
                child: AppLucideIcon(
                  icon,
                  key: ValueKey('fab-icon-$label'),
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration:
                    motion ? const Duration(milliseconds: 180) : Duration.zero,
                child: Text(
                  label,
                  key: ValueKey('fab-label-$label'),
                  style: AppTypography.badge.copyWith(
                    fontSize: 10,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
