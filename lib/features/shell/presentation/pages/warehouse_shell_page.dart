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
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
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
import 'package:flutter_application_1/features/profile/presentation/pages/profile_page.dart';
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

  late List<_NavTabSpec> _tabs = _buildAllowedTabs();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _quickMenuCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 430),
      reverseDuration: const Duration(milliseconds: 290),
    );
    if (sl.isRegistered<SyncVersionService>()) {
      _syncTimer = Timer.periodic(
        const Duration(seconds: 18),
        (_) => _checkSyncVersions(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant _WarehouseShellView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      final previousKey = _tabs[_currentIndex].pageKey;
      final updatedTabs = _buildAllowedTabs();
      final nextIndex = updatedTabs.indexWhere((t) => t.pageKey == previousKey);
      setState(() {
        _tabs = updatedTabs;
        _currentIndex = nextIndex != -1 ? nextIndex : 0;
        _previousIndex = _currentIndex;
        if (_currentIndex >= _tabs.length) {
          _currentIndex = 0;
          _previousIndex = 0;
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSessionAccess();
      _checkSyncVersions();
    }
  }

  void _refreshSessionAccess() {
    if (!mounted) return;
    try {
      context.read<AuthBloc>().add(const AuthSessionRefreshed());
    } catch (_) {
      // AuthBloc may not be provided in isolated widget tests.
    }
  }

  Future<void> _checkSyncVersions() async {
    if (!mounted || !sl.isRegistered<SyncVersionService>()) return;
    try {
      final changed = await sl<SyncVersionService>().detectChangedModules();
      if (!mounted || changed.isEmpty) return;
      final itemsChanged =
          changed.contains('items') || changed.contains('item');
      final customersChanged =
          changed.contains('customers') || changed.contains('customer');

      if (widget.session.hasAccess(PageAccessKey.dashboard) &&
          (changed.contains('inward') ||
              changed.contains('outward') ||
              itemsChanged ||
              customersChanged ||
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
      if (itemsChanged && widget.session.hasAccess(PageAccessKey.item)) {
        context.read<CatalogBloc>().add(const CatalogItemsLoaded());
      }
      if (customersChanged &&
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
    // Standard 4-tab layout when Dashboard is enabled.
    const dashboardTabs = [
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

    // Exact Page Access order (excluding Backup & Reset) used to fill the
    // bottom bar dynamically so whichever screens the admin enables appear
    // in order, starting with the first permitted screen.
    const pageAccessOrderTabs = [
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
        pageKey: PageAccessKey.pi,
        label: 'PI',
        icon: LucideGlyph.receipt,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.inventory,
        label: 'Inventory',
        icon: LucideGlyph.warehouse,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.employees,
        label: 'Attendance',
        icon: LucideGlyph.users,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.item,
        label: 'Items',
        icon: LucideGlyph.boxes,
        actionLabel: 'Add Item',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.customer,
        label: 'Parties',
        icon: LucideGlyph.user,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.report,
        label: 'Reports',
        icon: LucideGlyph.barChart2,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.users,
        label: 'Users',
        icon: LucideGlyph.shieldCheck,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
      _NavTabSpec(
        pageKey: PageAccessKey.history,
        label: 'History',
        icon: LucideGlyph.history,
        actionLabel: 'New',
        actionIcon: LucideGlyph.plus,
      ),
    ];

    final hasDashboard = widget.session.hasAccess(PageAccessKey.dashboard);
    final allowed = (hasDashboard ? dashboardTabs : pageAccessOrderTabs)
        .where((t) => widget.session.hasAccess(t.pageKey))
        .toList();

    if (hasDashboard) {
      for (final tab in pageAccessOrderTabs) {
        if (allowed.length >= 4) break;
        if (widget.session.hasAccess(tab.pageKey) &&
            !allowed.any((t) => t.pageKey == tab.pageKey)) {
          allowed.add(tab);
        }
      }
    }

    if (allowed.length > 4) {
      return allowed.take(4).toList();
    }
    return allowed.isEmpty ? [dashboardTabs.first] : allowed;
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

  void _openProfilePage() {
    _setQuickMenuOpen(false);
    final summary = context.read<DashboardBloc>().state.summary;
    AuthBloc? authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      authBloc = null;
    }
    final allowMotion = AppMotion.enabled(context);
    final profileWidget = ProfilePage(
      session: widget.session,
      soundService: sl<SoundEffectService>(),
      summary: summary,
      onOpenCustomers: _openCustomersPage,
      onOpenUsers: _openUsersPage,
      onOpenPi: _openPiPage,
      onOpenInventory: _openInventoryPage,
      onOpenEmployees: _openEmployeesPage,
      onOpenReports: _openReportsPage,
      onOpenHistory: _openHistoryPage,
    );
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration:
            allowMotion ? const Duration(milliseconds: 300) : Duration.zero,
        reverseTransitionDuration:
            allowMotion ? const Duration(milliseconds: 220) : Duration.zero,
        pageBuilder: (routeContext, _, _) => authBloc != null
            ? BlocProvider<AuthBloc>.value(
                value: authBloc,
                child: profileWidget,
              )
            : profileWidget,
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

  void _openCustomersPage() {
    _setQuickMenuOpen(false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<CustomerBloc>()),
            BlocProvider.value(value: context.read<CatalogBloc>()),
          ],
          child: CustomersPage(
            onDataMutated: _refreshDashboard,
            onOpenProfile: _openProfilePage,
          ),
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
          child: UsersPage(onOpenProfile: _openProfilePage),
        ),
      ),
    );
  }

  void _openCatalogPage() {
    if (!widget.session.hasAccess(PageAccessKey.item)) return;
    _setQuickMenuOpen(false);
    if (_tabs.any((t) => t.pageKey == PageAccessKey.item)) {
      _selectPageKey(PageAccessKey.item);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<CatalogBloc>(),
          child: CatalogPage(
            hubName: widget.session.hubName,
            onDataMutated: _refreshDashboard,
            onOpenProfile: _openProfilePage,
          ),
        ),
      ),
    );
  }

  void _openPiPage() {
    if (!widget.session.hasAccess(PageAccessKey.pi)) return;
    if (_tabs.any((t) => t.pageKey == PageAccessKey.pi)) {
      _selectPageKey(PageAccessKey.pi);
      return;
    }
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
          child: PiPage(
            onDataMutated: _refreshDashboard,
            onOpenProfile: _openProfilePage,
          ),
        ),
      ),
    );
  }

  void _openInventoryPage() {
    if (!widget.session.hasAccess(PageAccessKey.inventory) &&
        !widget.session.hasAccess(PageAccessKey.outward)) {
      return;
    }
    if (_tabs.any((t) => t.pageKey == PageAccessKey.inventory)) {
      _selectPageKey(PageAccessKey.inventory);
      return;
    }
    _setQuickMenuOpen(false);
    context.read<InventoryBloc>().add(const InventoryLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<InventoryBloc>(),
          child: InventoryPage(
            onDataMutated: _refreshDashboard,
            onOpenProfile: _openProfilePage,
          ),
        ),
      ),
    );
  }

  void _openEmployeesPage() {
    if (!widget.session.hasAccess(PageAccessKey.employees)) return;
    if (_tabs.any((t) => t.pageKey == PageAccessKey.employees)) {
      _selectPageKey(PageAccessKey.employees);
      return;
    }
    _setQuickMenuOpen(false);
    context.read<EmployeesBloc>().add(const EmployeesLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<EmployeesBloc>(),
          child: EmployeesPage(onOpenProfile: _openProfilePage),
        ),
      ),
    );
  }

  void _openReportsPage() {
    if (!widget.session.hasAccess(PageAccessKey.report)) return;
    if (_tabs.any((t) => t.pageKey == PageAccessKey.report)) {
      _selectPageKey(PageAccessKey.report);
      return;
    }
    _setQuickMenuOpen(false);
    context.read<ReportsBloc>().add(const ReportsLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<ReportsBloc>()),
            BlocProvider.value(value: context.read<CustomerBloc>()),
          ],
          child: ReportsPage(onOpenProfile: _openProfilePage),
        ),
      ),
    );
  }

  void _openHistoryPage() {
    if (!widget.session.isAdmin) return;
    if (_tabs.any((t) => t.pageKey == PageAccessKey.history)) {
      _selectPageKey(PageAccessKey.history);
      return;
    }
    _setQuickMenuOpen(false);
    context.read<HistoryBloc>().add(const HistoryLoaded());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<HistoryBloc>(),
          child: HistoryPage(onOpenProfile: _openProfilePage),
        ),
      ),
    );
  }

  void _handleFabPressed() {
    final activeKey = _tabs[_currentIndex].pageKey;
    switch (activeKey) {
      case PageAccessKey.inward:
        showReceiveReceiptSheet(context);
      case PageAccessKey.outward:
        showCreateDispatchSheet(context);
      case PageAccessKey.item:
        showAddSkuSheet(context);
      default:
        _setQuickMenuOpen(!_quickMenuOpen);
    }
  }

  List<_QuickActionSpec> _buildQuickActions() {
    return <_QuickActionSpec>[
      if (widget.session.hasAccess(PageAccessKey.item))
        _QuickActionSpec(
          icon: LucideGlyph.boxes,
          label: 'Items',
          avatarBg: const Color(0xFFFFF1E6),
          avatarFg: const Color(0xFFEA580C),
          onTap: _openCatalogPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.outward))
        _QuickActionSpec(
          icon: LucideGlyph.arrowUpRight,
          label: 'Dispatch',
          avatarBg: const Color(0xFFE0F2FE),
          avatarFg: const Color(0xFF0284C7),
          onTap: () {
            _selectPageKey(PageAccessKey.outward);
            showCreateDispatchSheet(context);
          },
        ),
      if (widget.session.hasAccess(PageAccessKey.inward))
        _QuickActionSpec(
          icon: LucideGlyph.arrowDownLeft,
          label: 'Receive stock',
          avatarBg: const Color(0xFFDCFCE7),
          avatarFg: const Color(0xFF15803D),
          onTap: () {
            _selectPageKey(PageAccessKey.inward);
            showReceiveReceiptSheet(context);
          },
        ),
      if (widget.session.hasAccess(PageAccessKey.customer))
        _QuickActionSpec(
          icon: LucideGlyph.users,
          label: 'Parties',
          avatarBg: const Color(0xFFEEF2FF),
          avatarFg: const Color(0xFF4F46E5),
          onTap: _openCustomersPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.pi))
        _QuickActionSpec(
          icon: LucideGlyph.receipt,
          label: 'Purchase (PI)',
          avatarBg: const Color(0xFFFEF3C7),
          avatarFg: const Color(0xFFB45309),
          onTap: _openPiPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.inventory) ||
          widget.session.hasAccess(PageAccessKey.outward))
        _QuickActionSpec(
          icon: LucideGlyph.warehouse,
          label: widget.session.hasAccess(PageAccessKey.inventory)
              ? 'Inventory'
              : 'Stock (-)',
          avatarBg: const Color(0xFFCCFBF1),
          avatarFg: const Color(0xFF0F766E),
          onTap: _openInventoryPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.employees))
        _QuickActionSpec(
          icon: LucideGlyph.user,
          label: 'Attendance',
          avatarBg: const Color(0xFFF3E8FF),
          avatarFg: const Color(0xFF7C3AED),
          onTap: _openEmployeesPage,
        ),
      if (widget.session.hasAccess(PageAccessKey.report))
        _QuickActionSpec(
          icon: LucideGlyph.barChart2,
          label: 'Reports',
          avatarBg: const Color(0xFFE0E7FF),
          avatarFg: const Color(0xFF2563EB),
          onTap: _openReportsPage,
        ),
      if (widget.session.isAdmin)
        _QuickActionSpec(
          icon: LucideGlyph.history,
          label: 'Activity History',
          avatarBg: const Color(0xFFFFE4E6),
          avatarFg: const Color(0xFFBE123C),
          onTap: _openHistoryPage,
        ),
      if (widget.session.isAdmin)
        _QuickActionSpec(
          icon: LucideGlyph.shieldCheck,
          label: 'Users & RBAC',
          avatarBg: const Color(0xFFFFEDD5),
          avatarFg: const Color(0xFFC2410C),
          onTap: _openUsersPage,
        ),
      _QuickActionSpec(
        icon: LucideGlyph.user,
        label: 'Profile',
        avatarBg: const Color(0xFFFCE7F3),
        avatarFg: const Color(0xFFDB2777),
        onTap: _openProfilePage,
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
          onOpenProfile: _openProfilePage,
        ),
      PageAccessKey.outward => OutwardPage(
          hubName: widget.session.hubName,
          onDataMutated: _refreshDashboard,
          onOpenProfile: _openProfilePage,
        ),
      PageAccessKey.pi => PiPage(onOpenProfile: _openProfilePage),
      PageAccessKey.inventory => InventoryPage(
          onDataMutated: _refreshDashboard,
          onOpenProfile: _openProfilePage,
        ),
      PageAccessKey.employees => EmployeesPage(onOpenProfile: _openProfilePage),
      PageAccessKey.customer => CustomersPage(
          onDataMutated: _refreshDashboard,
          onOpenProfile: _openProfilePage,
        ),
      PageAccessKey.report => ReportsPage(onOpenProfile: _openProfilePage),
      PageAccessKey.users => UsersPage(onOpenProfile: _openProfilePage),
      PageAccessKey.history => HistoryPage(onOpenProfile: _openProfilePage),
      _ => CatalogPage(
          hubName: widget.session.hubName,
          onDataMutated: _refreshDashboard,
          onOpenProfile: _openProfilePage,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = _tabs[_currentIndex];
    final slideForward = _currentIndex >= _previousIndex;
    final motion = AppMotion.enabled(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_quickMenuOpen) {
          _setQuickMenuOpen(false);
          return;
        }
        final allowMotion = AppMotion.enabled(context);
        final shouldExit = await showGeneralDialog<bool>(
          context: context,
          barrierDismissible: true,
          barrierLabel: 'Exit App',
          barrierColor: Colors.black.withValues(alpha: 0.38),
          transitionDuration: allowMotion
              ? const Duration(milliseconds: 260)
              : Duration.zero,
          pageBuilder: (dialogContext, _, _) => Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 310,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF111827).withValues(alpha: 0.16),
                      blurRadius: 32,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFFFFF1E6),
                      child: const AppLucideIcon(
                        LucideGlyph.alertTriangle,
                        size: 24,
                        color: AppColors.accentOrange,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Exit App?',
                      style: AppTypography.sectionTitle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Are you sure you want to exit the app?',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMuted.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryActionButton(
                            height: 46,
                            label: 'No',
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PrimaryActionButton(
                            height: 46,
                            label: 'Yes',
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          transitionBuilder: (_, anim, _, child) {
            if (!allowMotion) return child;
            final curved = CurvedAnimation(
              parent: anim,
              curve: Curves.easeOutBack,
              reverseCurve: Curves.easeIn,
            );
            return FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
        if (shouldExit == true && mounted) {
          await SystemNavigator.pop();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Pages fill full viewport height so content scrolls smoothly behind the floating glass bar.
            ClipRect(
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

            // Soft blurred scrim when the tab bar is expanded (tap outside to collapse).
            AnimatedBuilder(
              animation: _quickMenuCtrl,
              builder: (context, _) {
                if (!_quickMenuOpen && _quickMenuCtrl.isDismissed) {
                  return const SizedBox.shrink();
                }
                final t = _quickMenuCtrl.value;
                final backdropT = Curves.easeOut.transform(t);
                final sigma = 8.0 * backdropT;
                return Positioned.fill(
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
                          color: const Color(0xFF0F172A).withValues(
                            alpha: 0.18 * backdropT,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // Unified dark navy-obsidian morphing expandable bottom navigation capsule.
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: SafeArea(
                top: false,
                bottom: true,
                maintainBottomViewPadding: true,
                child: AnimatedBuilder(
                  animation: _quickMenuCtrl,
                  builder: (context, _) {
                    final actions = _buildQuickActions();
                    final bottomInset = MediaQuery.paddingOf(context).bottom;
                    final maxExpandedH = (MediaQuery.sizeOf(context).height -
                            bottomInset -
                            110)
                        .clamp(280.0, 480.0);

                    return _ExpandableMorphNavPill(
                      progress: _quickMenuCtrl.value,
                      tabs: _tabs,
                      currentIndex: _currentIndex,
                      activeTab: activeTab,
                      isMenuOpen: _quickMenuOpen,
                      onSelected: _selectTab,
                      onFabPressed: _handleFabPressed,
                      actions: actions,
                      maxExpandedHeight: maxExpandedH,
                    );
                  },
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

class _QuickGridTile extends StatefulWidget {
  const _QuickGridTile({required this.spec});

  final _QuickActionSpec spec;

  @override
  State<_QuickGridTile> createState() => _QuickGridTileState();
}

class _QuickGridTileState extends State<_QuickGridTile> {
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
        scale: (_pressed && motion) ? 0.92 : 1.0,
        duration: motion ? const Duration(milliseconds: 110) : Duration.zero,
        curve: Curves.easeOut,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: widget.spec.avatarBg,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: AppLucideIcon(
                widget.spec.icon,
                size: 22,
                strokeWidth: 1.9,
                color: widget.spec.avatarFg,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.spec.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.meta.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFF1F5F9),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandableMorphNavPill extends StatelessWidget {
  const _ExpandableMorphNavPill({
    required this.progress,
    required this.tabs,
    required this.currentIndex,
    required this.activeTab,
    required this.isMenuOpen,
    required this.onSelected,
    required this.onFabPressed,
    required this.actions,
    required this.maxExpandedHeight,
  });

  final double progress;
  final List<_NavTabSpec> tabs;
  final int currentIndex;
  final _NavTabSpec activeTab;
  final bool isMenuOpen;
  final ValueChanged<int> onSelected;
  final VoidCallback onFabPressed;
  final List<_QuickActionSpec> actions;
  final double maxExpandedHeight;

  static const Color _capsuleBg = Color(0xFF161F2A);
  static const double _collapsedHeight = 68.0;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);
    final animDuration =
        motion ? const Duration(milliseconds: 260) : Duration.zero;
    final t = progress.clamp(0.0, 1.0);
    // Crisp ease-out deceleration matching Expandable Tab Bar.mp4
    final morphT = const Cubic(0.22, 1.0, 0.36, 1.0).transform(t);

    const columns = 3;
    final rowCount = (actions.length / columns).ceil().clamp(1, 5);
    const tileRowHeight = 82.0;
    const rowSpacing = 10.0;
    const gridVerticalPadding = 28.0;
    final targetExpandedHeight = (rowCount * tileRowHeight +
            (rowCount - 1) * rowSpacing +
            gridVerticalPadding +
            _collapsedHeight +
            1.0)
        .clamp(_collapsedHeight + 120.0, maxExpandedHeight);

    final currentHeight =
        lerpDouble(_collapsedHeight, targetExpandedHeight, morphT)!;
    final currentRadius = lerpDouble(34.0, 28.0, morphT)!;

    // Crossfade with signature motion blur (tabs blur out -> grid & hint blur in)
    final tabOpacity = (1.0 - (t / 0.28)).clamp(0.0, 1.0);
    final tabBlur = motion ? (7.0 * (1.0 - tabOpacity)) : 0.0;

    final rawGridT = ((t - 0.14) / 0.86).clamp(0.0, 1.0);
    final gridCurve = Curves.easeOutCubic.transform(rawGridT);
    final gridOpacity = Curves.easeOut.transform(rawGridT).clamp(0.0, 1.0);
    final gridBlur = motion ? (9.0 * (1.0 - gridCurve)) : 0.0;

    final hintOpacity = ((t - 0.28) / 0.72).clamp(0.0, 1.0);
    final capsuleAlpha = lerpDouble(0.95, 0.97, morphT)!;

    return Container(
      height: currentHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(currentRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B121C).withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(currentRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: currentHeight,
            decoration: BoxDecoration(
              color: _capsuleBg.withValues(alpha: capsuleAlpha),
              borderRadius: BorderRadius.circular(currentRadius),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.09),
                width: 1,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Expanded quick-action grid above the bottom bar row.
                if (t > 0.06)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    bottom: _collapsedHeight + 1.0,
                    child: IgnorePointer(
                      ignoring: t < 0.65,
                      child: Opacity(
                        opacity: gridOpacity,
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: gridBlur,
                            sigmaY: gridBlur,
                          ),
                          child: Transform.scale(
                            alignment: Alignment.bottomCenter,
                            scale: 0.92 + 0.08 * gridCurve,
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(14, 16, 14, 12),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  const gap = 8.0;
                                  final tileWidth = (constraints.maxWidth -
                                          gap * (columns - 1)) /
                                      columns;
                                  return Wrap(
                                    spacing: gap,
                                    runSpacing: rowSpacing,
                                    children:
                                        List.generate(actions.length, (i) {
                                      return SizedBox(
                                        width: tileWidth,
                                        child: _QuickGridTile(spec: actions[i]),
                                      );
                                    }),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Subtle divider between expanded grid and anchored bottom row.
                if (t > 0.12)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: _collapsedHeight,
                    child: Opacity(
                      opacity: gridOpacity * 0.9,
                      child: Container(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.09),
                      ),
                    ),
                  ),

                // Always-anchored bottom row: [4 tabs OR "Quick actions" hint] | [+ / × orange circle]
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: _collapsedHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 7, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Collapsed 4 stacked tabs with sliding cream/peach active pill.
                                if (tabOpacity > 0.01)
                                  IgnorePointer(
                                    ignoring: t > 0.15,
                                    child: Opacity(
                                      opacity: tabOpacity,
                                      child: ImageFiltered(
                                        imageFilter: ImageFilter.blur(
                                          sigmaX: tabBlur,
                                          sigmaY: tabBlur,
                                        ),
                                        child: Transform.scale(
                                          scale: 0.94 + 0.06 * tabOpacity,
                                          child: LayoutBuilder(
                                            builder: (context, constraints) {
                                              final count = tabs.length;
                                              final tabWidth = count <= 0
                                                  ? 0.0
                                                  : constraints.maxWidth /
                                                      count;
                                              return Stack(
                                                children: [
                                                  AnimatedPositioned(
                                                    duration: animDuration,
                                                    curve: Curves.easeOutCubic,
                                                    left: currentIndex *
                                                        tabWidth,
                                                    top: 0,
                                                    bottom: 0,
                                                    width: tabWidth,
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFFCEEE2,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(28),
                                                      ),
                                                    ),
                                                  ),
                                                  for (var index = 0;
                                                      index < count;
                                                      index++)
                                                    Positioned(
                                                      left: index * tabWidth,
                                                      top: 0,
                                                      bottom: 0,
                                                      width: tabWidth,
                                                      child: _DarkNavTabItem(
                                                        key: ValueKey(
                                                          'nav-${tabs[index].label.toLowerCase()}',
                                                        ),
                                                        item: tabs[index],
                                                        active: index ==
                                                            currentIndex,
                                                        onTap: () =>
                                                            onSelected(index),
                                                      ),
                                                    ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                // Subtle title shown in bottom row when quick menu is expanded.
                                if (hintOpacity > 0.01)
                                  IgnorePointer(
                                    child: Opacity(
                                      opacity: hintOpacity,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(left: 14),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 7,
                                                height: 7,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFFF46A21),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 9),
                                              Text(
                                                'Quick actions',
                                                style: AppTypography.cardTitle
                                                    .copyWith(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.92),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // Subtle vertical hairline divider matching the reference screenshot.
                          Container(
                            width: 1,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 7),
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          _ContextualActionOval(
                            tab: activeTab,
                            isMenuOpen: isMenuOpen,
                            onPressed: onFabPressed,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkNavTabItem extends StatelessWidget {
  const _DarkNavTabItem({
    super.key,
    required this.item,
    required this.active,
    required this.onTap,
  });

  final _NavTabSpec item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = active ? const Color(0xFF161B26) : const Color(0xFFE2E8F0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppLucideIcon(
                item.icon,
                size: 20,
                strokeWidth: active ? 2.0 : 1.75,
                color: fgColor,
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: AppTypography.meta.copyWith(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: fgColor,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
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
    final label =
        (isHome && widget.isMenuOpen) ? 'Close' : widget.tab.actionLabel;
    final icon = (isHome && widget.isMenuOpen)
        ? LucideGlyph.x
        : widget.tab.actionIcon;

    return Semantics(
      label: label,
      button: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          key: const ValueKey('nav-fab'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: AnimatedScale(
            scale: (_pressed && motion) ? 0.92 : 1.0,
            duration: motion ? const Duration(milliseconds: 140) : Duration.zero,
            curve: Curves.easeOut,
            child: Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFF8A34),
                    Color(0xFFF46A21),
                    Color(0xFFEA580C),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration:
                    motion ? const Duration(milliseconds: 220) : Duration.zero,
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => RotationTransition(
                  turns:
                      Tween<double>(begin: 0.75, end: 1.0).animate(animation),
                  child: FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                ),
                child: AppLucideIcon(
                  icon,
                  key: ValueKey('fab-icon-$label'),
                  color: Colors.white,
                  size: 24,
                  strokeWidth: 2.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
