import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/catalog/presentation/pages/catalog_page.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/dashboard/presentation/pages/home_page.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';
import 'package:flutter_application_1/features/inward/presentation/pages/inward_page.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';
import 'package:flutter_application_1/features/outward/presentation/pages/outward_page.dart';

class WarehouseShellPage extends StatelessWidget {
  const WarehouseShellPage({super.key, required this.session});

  final UserSession session;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<DashboardBloc>()..add(const DashboardLoaded()),
        ),
        BlocProvider(
          create: (_) => sl<InwardBloc>()..add(const InwardReceiptsLoaded()),
        ),
        BlocProvider(
          create: (_) => sl<OutwardBloc>()..add(const OutwardOrdersLoaded()),
        ),
        BlocProvider(
          create: (_) => sl<CatalogBloc>()..add(const CatalogItemsLoaded()),
        ),
      ],
      child: _WarehouseShellView(session: session),
    );
  }
}

class _WarehouseShellView extends StatefulWidget {
  const _WarehouseShellView({required this.session});

  final UserSession session;

  @override
  State<_WarehouseShellView> createState() => _WarehouseShellViewState();
}

class _WarehouseShellViewState extends State<_WarehouseShellView> {
  int _currentIndex = 0;
  int _previousIndex = 0;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = index;
    });
  }

  void _refreshDashboard() {
    context.read<DashboardBloc>().add(const DashboardLoaded());
  }

  void _openLowStockItems() {
    context.read<CatalogBloc>().add(const CatalogFilterChanged(CatalogFilter.lowStock));
    _selectTab(3);
  }

  void _handleFabPressed() {
    switch (_currentIndex) {
      case 0:
        _showHomeQuickActions();
      case 1:
        showReceiveReceiptSheet(context);
      case 2:
        showCreateDispatchSheet(context);
      case 3:
        showAddSkuSheet(context);
    }
  }

  void _showHomeQuickActions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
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
                Text('Quick Warehouse Action', style: AppTypography.sectionTitle),
                const SizedBox(height: 14),
                _QuickActionTile(
                  title: 'Receive Inward PO',
                  subtitle: 'Log supplier shipment at dock',
                  color: AppColors.success,
                  tint: AppColors.successTint,
                  animType: UseAnimType.arrowDown,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _selectTab(1);
                    showReceiveReceiptSheet(context);
                  },
                ),
                const SizedBox(height: 10),
                _QuickActionTile(
                  title: 'Dispatch Outward Order',
                  subtitle: 'Create shipment & notify carrier',
                  color: AppColors.info,
                  tint: AppColors.infoTint,
                  animType: UseAnimType.truck,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _selectTab(2);
                    showCreateDispatchSheet(context);
                  },
                ),
                const SizedBox(height: 10),
                _QuickActionTile(
                  title: 'Add Catalog SKU',
                  subtitle: 'Assign bin & reorder threshold',
                  color: AppColors.primary,
                  tint: AppColors.primaryTint,
                  animType: UseAnimType.box,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _selectTab(3);
                    showAddSkuSheet(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        session: widget.session,
        soundService: sl<SoundEffectService>(),
        onNavigateTab: _selectTab,
        onOpenLowStock: _openLowStockItems,
      ),
      InwardPage(
        hubName: widget.session.hubName,
        onDataMutated: _refreshDashboard,
      ),
      OutwardPage(
        hubName: widget.session.hubName,
        onDataMutated: _refreshDashboard,
      ),
      CatalogPage(
        hubName: widget.session.hubName,
        onDataMutated: _refreshDashboard,
      ),
    ];

    final slideForward = _currentIndex >= _previousIndex;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final isIncoming = child.key == ValueKey(_currentIndex);
              final beginOffset = isIncoming
                  ? Offset(slideForward ? 0.06 : -0.06, 0)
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
              key: ValueKey(_currentIndex),
              child: pages[_currentIndex],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: _SlidingFloatingNavPill(
                      currentIndex: _currentIndex,
                      onSelected: _selectTab,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ContextualActionFab(
                    currentIndex: _currentIndex,
                    onPressed: _handleFabPressed,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating pill bottom navigation bar with physically sliding active indicator & Lottie icons.
class _SlidingFloatingNavPill extends StatelessWidget {
  const _SlidingFloatingNavPill({
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (label: 'Home', anim: UseAnimType.home),
      (label: 'Inward', anim: UseAnimType.arrowDown),
      (label: 'Outward', anim: UseAnimType.truck),
      (label: 'Items', anim: UseAnimType.box),
    ];

    return Container(
      height: 68,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                left: currentIndex * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
              Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final active = index == currentIndex;
                  final fgColor = active ? AppColors.primary : AppColors.textSecondary;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedScale(
                            scale: active ? 1.1 : 1.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutBack,
                            child: UseAnimationIcon(
                              type: item.anim,
                              size: 21,
                              color: fgColor,
                              animate: active,
                              triggerKey: active ? currentIndex : -1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              color: fgColor,
                            ),
                            child: Text(item.label),
                          ),
                        ],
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

class _ContextualActionFab extends StatefulWidget {
  const _ContextualActionFab({
    required this.currentIndex,
    required this.onPressed,
  });

  final int currentIndex;
  final VoidCallback onPressed;

  @override
  State<_ContextualActionFab> createState() => _ContextualActionFabState();
}

class _ContextualActionFabState extends State<_ContextualActionFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (widget.currentIndex) {
      0 => ('New', Icons.add_rounded),
      1 => ('Receive', Icons.inventory_2_outlined),
      2 => ('Dispatch', Icons.local_shipping_outlined),
      _ => ('Add SKU', Icons.add_rounded),
    };

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.34),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: anim,
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Column(
              key: ValueKey(label),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 22),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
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

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.tint,
    required this.animType,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color color;
  final Color tint;
  final UseAnimType animType;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: UseAnimationIcon(
                type: animType,
                size: 22,
                color: color,
              ),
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
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
