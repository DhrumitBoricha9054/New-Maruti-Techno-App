import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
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

  void _openItemActions(CatalogItem item) {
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
                  'Weight: ${item.formattedWeight}${item.description.isNotEmpty ? ' · ${item.description}' : ''}',
                  style: AppTypography.meta,
                ),
                const SizedBox(height: 16),
                PrimaryActionButton(
                  label: 'Edit Item',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    showAddSkuSheet(context, existing: item);
                  },
                ),
                const SizedBox(height: 10),
                SecondaryActionButton(
                  label: 'Delete Item',
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    final ok = await showWarehouseConfirmDialog(
                      context,
                      title: 'Delete ${item.name}?',
                      subtitle:
                          'Blocked if this item is referenced by inward or outward entries.',
                      confirmLabel: 'Delete',
                    );
                    if (ok && mounted) {
                      context
                          .read<CatalogBloc>()
                          .add(CatalogItemDeleted(item.id));
                    }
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
    return MultiBlocListener(
      listeners: [
        BlocListener<CatalogBloc, CatalogState>(
          listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
          listener: (context, state) {
            if (state.bannerTitle != null) {
              showWarehouseSuccessBanner(
                context,
                title: state.bannerTitle!,
                subtitle: 'Items synced',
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
                title: 'Item Error',
                subtitle: state.errorMessage!,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
          final filtered = state.filteredItems;

          return Column(
            children: [
              WarehouseTabHeader(
                title: 'Item catalog',
                subtitle: '${state.items.length} items · ${widget.hubName}',
                onLogoTap: () =>
                    context.read<CatalogBloc>().add(const CatalogItemsLoaded()),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    context.read<CatalogBloc>().add(const CatalogItemsLoaded());
                  },
                  child: ListView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      10,
                      AppSpacing.lg,
                      20,
                    ),
                    children: [
                      WarehouseSearchBar(
                        controller: _searchController,
                        hintText: 'Search item name or description',
                        onChanged: (q) => context
                            .read<CatalogBloc>()
                            .add(CatalogSearchChanged(q)),
                        onClear: () => context
                            .read<CatalogBloc>()
                            .add(const CatalogSearchChanged('')),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SegmentedFilterBar<CatalogFilter>(
                        selected: state.filter,
                        onSelected: (f) => context
                            .read<CatalogBloc>()
                            .add(CatalogFilterChanged(f)),
                        items: const [
                          FilterSegmentItem(
                              value: CatalogFilter.all, label: 'All Items'),
                          FilterSegmentItem(
                              value: CatalogFilter.withWeight,
                              label: 'Weighted'),
                          FilterSegmentItem(
                              value: CatalogFilter.zeroWeight,
                              label: 'No Weight'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.status == CatalogLoadStatus.loading &&
                          state.items.isEmpty)
                        const WarehouseListSkeleton(showActionButton: false)
                      else if (state.status == CatalogLoadStatus.failure)
                        WarehouseErrorCard(
                          title: 'Could not load items',
                          subtitle:
                              state.errorMessage ?? 'Check your connection.',
                          onRetry: () => context
                              .read<CatalogBloc>()
                              .add(const CatalogItemsLoaded()),
                        )
                      else if (filtered.isEmpty)
                        WarehouseEmptyCard(
                          title: 'No items found',
                          subtitle: 'Try another search or add a new item.',
                          actionLabel: 'Clear search',
                          onAction: () {
                            _searchController.clear();
                            context.read<CatalogBloc>()
                              ..add(const CatalogSearchChanged(''))
                              ..add(
                                  const CatalogFilterChanged(CatalogFilter.all));
                          },
                        )
                      else
                        ...filtered.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: WarehouseCard(
                              onTap: () => _openItemActions(item),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: item.weight > 0
                                          ? AppColors.primaryTint
                                          : AppColors.neutralTint,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: AppLucideIcon(
                                      LucideGlyph.boxes,
                                      color: item.weight > 0
                                          ? AppColors.primary
                                          : AppColors.neutral,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: AppTypography.cardTitle,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.description.isEmpty
                                              ? 'Item #${item.id}'
                                              : item.description,
                                          style: AppTypography.meta,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: item.formattedWeight,
                                    tone: item.weight > 0
                                        ? StatusTone.info
                                        : StatusTone.neutral,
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
            ],
          );
        },
      ),
    );
  }
}

/// Modal form triggered by `Add Item` oval button on the Item catalog screen.
Future<void> showAddSkuSheet(
  BuildContext context, {
  CatalogItem? existing,
}) async {
  final catalogBloc = context.read<CatalogBloc>();
  final nameController = TextEditingController(text: existing?.name ?? '');
  final weightController = TextEditingController(
    text: existing != null && existing.weight > 0
        ? existing.weight.toStringAsFixed(3)
        : '',
  );
  final descController =
      TextEditingController(text: existing?.description ?? '');

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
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
                Text(
                  existing == null ? 'Add Catalog Item' : 'Edit Catalog Item',
                  style: AppTypography.sectionTitle,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    hintText: 'Item name (e.g. LED Housing)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    hintText: 'Weight in kg (optional, e.g. 0.231)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    hintText: 'Description (optional)',
                  ),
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
                        label: existing == null ? 'Create Item' : 'Save Item',
                        onPressed: () {
                          final weight =
                              double.tryParse(weightController.text.trim()) ??
                                  0.0;
                          if (existing == null) {
                            catalogBloc.add(
                              CatalogItemCreated(
                                name: nameController.text,
                                weight: weight,
                                description: descController.text,
                              ),
                            );
                          } else {
                            catalogBloc.add(
                              CatalogItemUpdated(
                                id: existing.id,
                                name: nameController.text,
                                weight: weight,
                                description: descController.text,
                              ),
                            );
                          }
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
}
