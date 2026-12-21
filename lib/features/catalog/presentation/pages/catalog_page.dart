import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/scanner_modal.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.hubName,
    required this.onDataMutated,
  });

  final String hubName;
  final VoidCallback onDataMutated;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openScanner() async {
    final scanned = await showQuickScannerSheet(
      context,
      title: 'Scan SKU or Bin Tag',
      quickCodes: const [
        (code: 'LC-DRV-24V', label: '24V Constant Driver 150W'),
        (code: 'LC-DIM-04', label: 'DALI Wall Dimmer Module'),
        (code: 'LC-TRK-2M', label: 'Recessed Track Rail 2m'),
      ],
    );
    if (scanned != null && mounted) {
      _searchController.text = scanned;
      context.read<CatalogBloc>().add(CatalogSearchChanged(scanned));
    }
  }

  void _openRestockSheet(CatalogItem item) {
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
              Text(item.name, style: AppTypography.sectionTitle),
              const SizedBox(height: 4),
              Text(
                '${item.sku} · ${item.binLocation} · Currently ${item.quantity} units',
                style: AppTypography.meta,
              ),
              const SizedBox(height: 16),
              Text('Quick Restock Bin', style: AppTypography.body),
              const SizedBox(height: 10),
              Row(
                children: [25, 50, 100].map((amount) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: amount == 100 ? 0 : 8),
                      child: SecondaryActionButton(
                        label: '+$amount',
                        onPressed: () {
                          context.read<CatalogBloc>().add(
                                CatalogItemRestocked(
                                  sku: item.sku,
                                  addedUnits: amount,
                                ),
                              );
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              PrimaryActionButton(
                label: 'Close',
                onPressed: () => Navigator.of(sheetContext).pop(),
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
    return MultiBlocListener(
      listeners: [
        BlocListener<CatalogBloc, CatalogState>(
          listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
          listener: (context, state) {
            if (state.bannerTitle != null) {
              showWarehouseSuccessBanner(
                context,
                title: state.bannerTitle!,
                subtitle: 'Catalog stock updated',
              );
              widget.onDataMutated();
            }
          },
        ),
        BlocListener<CatalogBloc, CatalogState>(
          listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
          listener: (context, state) {
            if (state.errorMessage != null) {
              showWarehouseAlertBanner(
                context,
                title: 'Catalog Alert',
                subtitle: state.errorMessage!,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
        final filtered = state.filteredItems;

        return SafeArea(
          bottom: false,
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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Item catalog', style: AppTypography.screenTitle),
                      const SizedBox(height: 2),
                      Text(
                        '${1414 + state.items.length} active SKUs, ${widget.hubName}',
                        style: AppTypography.meta,
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _openScanner,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.5),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 21,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            WarehouseSearchBar(
              controller: _searchController,
              hintText: 'Search SKU or bin',
              onChanged: (q) =>
                  context.read<CatalogBloc>().add(CatalogSearchChanged(q)),
              onClear: () =>
                  context.read<CatalogBloc>().add(const CatalogSearchChanged('')),
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedFilterBar<CatalogFilter>(
              selected: state.filter,
              onSelected: (f) =>
                  context.read<CatalogBloc>().add(CatalogFilterChanged(f)),
              items: const [
                FilterSegmentItem(value: CatalogFilter.all, label: 'All SKUs'),
                FilterSegmentItem(value: CatalogFilter.drivers, label: 'Drivers'),
                FilterSegmentItem(value: CatalogFilter.tracks, label: 'Tracks'),
                FilterSegmentItem(value: CatalogFilter.lowStock, label: 'Low Stock'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.status == CatalogLoadStatus.loading && state.items.isEmpty)
              const WarehouseListSkeleton(
                showActionButton: false,
                showProgressBar: true,
              )
            else if (state.status == CatalogLoadStatus.failure)
              WarehouseErrorCard(
                title: 'Could not load catalog',
                onRetry: () =>
                    context.read<CatalogBloc>().add(const CatalogItemsLoaded()),
              )
            else if (filtered.isEmpty)
              WarehouseEmptyCard(
                title: 'No SKUs found',
                subtitle: 'Try another SKU or bin location.',
                actionLabel: 'Clear search',
                onAction: () {
                  _searchController.clear();
                  context.read<CatalogBloc>()
                    ..add(const CatalogSearchChanged(''))
                    ..add(const CatalogFilterChanged(CatalogFilter.all));
                },
              )
            else
              ...List.generate(filtered.length, (index) {
                final item = filtered[index];
                final (bg, fg, icon, label, tone, anim) = switch (item.health) {
                  StockHealth.critical => (
                      AppColors.criticalTint,
                      AppColors.critical,
                      Icons.bolt_rounded,
                      'Critical',
                      StatusTone.critical,
                      UseAnimType.alertCircle,
                    ),
                  StockHealth.lowStock => (
                      AppColors.warningTint,
                      AppColors.warning,
                      Icons.tune_rounded,
                      'Low Stock',
                      StatusTone.warning,
                      UseAnimType.alertTriangle,
                    ),
                  StockHealth.healthy => (
                      AppColors.successTint,
                      AppColors.success,
                      Icons.straighten_rounded,
                      'Healthy',
                      StatusTone.success,
                      UseAnimType.checkmark,
                    ),
                };

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: WarehouseCard(
                    onTap: () => _openRestockSheet(item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              alignment: Alignment.center,
                              child: Icon(icon, color: fg, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name, style: AppTypography.cardTitle),
                                  const SizedBox(height: 2),
                                  Text(item.sku, style: AppTypography.meta),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${item.quantity}',
                                    style: AppTypography.screenTitle,
                                  ),
                                  TextSpan(
                                    text: ' units',
                                    style: AppTypography.meta,
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(item.binLocation, style: AppTypography.meta),
                            const SizedBox(width: 10),
                            StatusPill(
                              label: label,
                              tone: tone,
                              animType: anim,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _AnimatedStockBar(
                          fillRatio: item.fillRatio,
                          reorderRatio: item.reorderRatio,
                          barColor: fg,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Reorder at ${item.reorderAt}',
                          style: AppTypography.meta,
                        ),
                      ],
                    ),
                  )
                      .animate(key: ValueKey('${item.sku}-${item.quantity}'))
                      .fadeIn(delay: (index * 40).ms, duration: 280.ms)
                      .slideY(begin: 0.04, end: 0),
                );
              }),
          ],
          ),
        );
      },
      ),
    );
  }
}

class _AnimatedStockBar extends StatelessWidget {
  const _AnimatedStockBar({
    required this.fillRatio,
    required this.reorderRatio,
    required this.barColor,
  });

  final double fillRatio;
  final double reorderRatio;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final markerLeft = (width * reorderRatio).clamp(6.0, width - 8.0);

        return SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 7,
                width: width,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fillRatio),
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Container(
                    height: 7,
                    width: width * value,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                },
              ),
              Positioned(
                left: markerLeft,
                child: Container(
                  width: 2.5,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Modal form triggered by `+ Add SKU` FAB on the Item catalog screen.
Future<void> showAddSkuSheet(BuildContext context) async {
  final skuController = TextEditingController();
  final nameController = TextEditingController();
  final qtyController = TextEditingController(text: '90');
  final reorderController = TextEditingController(text: '40');
  final binController = TextEditingController(text: 'Bay C-04');
  ItemCategory category = ItemCategory.drivers;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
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
                  Text('Add Catalog SKU', style: AppTypography.sectionTitle),
                  const SizedBox(height: 14),
                  TextField(
                    controller: skuController,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      hintText: 'SKU Code (e.g. LC-DRV-300)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      hintText: 'Product name',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            hintText: 'Units',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: reorderController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            hintText: 'Reorder at',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: binController,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            hintText: 'Bin (e.g. Bay C-04)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<ItemCategory>(
                          initialValue: category,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: ItemCategory.drivers,
                              child: Text('Drivers'),
                            ),
                            DropdownMenuItem(
                              value: ItemCategory.tracks,
                              child: Text('Tracks'),
                            ),
                            DropdownMenuItem(
                              value: ItemCategory.downlights,
                              child: Text('Downlights'),
                            ),
                            DropdownMenuItem(
                              value: ItemCategory.controls,
                              child: Text('Controls'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryActionButton(
                          label: 'Cancel',
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryActionButton(
                          label: 'Add SKU',
                          onPressed: () {
                            context.read<CatalogBloc>().add(
                                  CatalogItemAdded(
                                    sku: skuController.text,
                                    name: nameController.text,
                                    category: category,
                                    quantity: int.tryParse(qtyController.text) ?? 50,
                                    reorderAt:
                                        int.tryParse(reorderController.text) ?? 20,
                                    binLocation: binController.text,
                                  ),
                                );
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),
          );
        },
      );
    },
  );
}
