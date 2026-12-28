import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/segmented_filter_bar.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';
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
    final catalogBloc = context.read<CatalogBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final specs = [
          if (item.process.isNotEmpty) 'Process: ${item.process}',
          if (item.surfaceArea.isNotEmpty) 'Area: ${item.surfaceArea}',
          if (item.micron.isNotEmpty) 'Micron: ${item.micron}',
        ].join(' · ');

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WarehouseSheetHeader(
              title: item.name,
              trailing: StatusPill(
                label: item.isSystem ? 'System' : item.itemType.label,
                tone: item.isSupplier ? StatusTone.warning : StatusTone.info,
              ),
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            const SizedBox(height: 6),
            Text(
              item.isSupplier
                  ? 'Unit: ${item.unitFormat} · Stock: ${item.formattedStockQty}${item.description.isNotEmpty ? ' · ${item.description}' : ''}'
                  : 'Weight: ${item.formattedWeight} · Coating: ${item.formattedCoatingValue}${specs.isNotEmpty ? ' · $specs' : ''}${item.description.isNotEmpty ? ' · ${item.description}' : ''}',
              style: AppTypography.meta,
            ),
            if (item.isSystem) ...[
              const SizedBox(height: 14),
              Text(
                'System plating items stay in KG and cannot be edited or deleted.',
                style: AppTypography.meta,
              ),
            ] else ...[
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
                        'Blocked if this item is referenced by inward, outward, or purchase entries.',
                    confirmLabel: 'Delete',
                  );
                  if (ok && mounted) {
                    catalogBloc.add(CatalogItemDeleted(item.id));
                  }
                },
              ),
            ],
          ],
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
                        hintText: 'Search item name, process, or unit',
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
                            value: CatalogFilter.all,
                            label: 'All Items',
                          ),
                          FilterSegmentItem(
                            value: CatalogFilter.customer,
                            label: 'Customer',
                          ),
                          FilterSegmentItem(
                            value: CatalogFilter.supplier,
                            label: 'Supplier',
                          ),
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
                                const CatalogFilterChanged(CatalogFilter.all),
                              );
                          },
                        )
                      else
                        ...filtered.map((item) {
                          final subtitleParts = <String>[
                            if (item.isSupplier) ...[
                              'Stock: ${item.formattedStockQty}',
                              if (item.isSystem) 'System (KG)',
                            ] else ...[
                              if (item.process.isNotEmpty) item.process,
                              if (item.surfaceArea.isNotEmpty)
                                '${item.surfaceArea} mm²',
                              if (item.micron.isNotEmpty) '${item.micron} μm',
                              'Coating: ${item.formattedCoatingValue}',
                            ],
                            if (item.description.isNotEmpty) item.description,
                          ];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: WarehouseCard(
                              onTap: () => _openItemActions(item),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: item.isSupplier
                                          ? AppColors.warningTint
                                          : AppColors.primaryTint,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: AppLucideIcon(
                                      LucideGlyph.boxes,
                                      color: item.isSupplier
                                          ? AppColors.warning
                                          : AppColors.primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                item.name,
                                                style: AppTypography.cardTitle,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            StatusPill(
                                              label: item.itemType.label,
                                              tone: item.isSupplier
                                                  ? StatusTone.warning
                                                  : StatusTone.neutral,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          subtitleParts.isEmpty
                                              ? 'Item #${item.id}'
                                              : subtitleParts.join(' · '),
                                          style: AppTypography.meta,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: item.isSupplier
                                        ? item.unitFormat
                                        : item.formattedWeight,
                                    tone: item.isSupplier || item.weight > 0
                                        ? StatusTone.info
                                        : StatusTone.neutral,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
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
  ItemType itemType = existing?.itemType ?? ItemType.customer;
  String unitFormat = kSupplierUnitFormats.contains(existing?.unitFormat)
      ? existing!.unitFormat
      : 'PCS';

  final nameController = TextEditingController(text: existing?.name ?? '');
  final weightController = TextEditingController(
    text: existing != null && existing.weight > 0
        ? StockModeX.formatDecimal(existing.weight)
        : '',
  );
  String selectedProcess = existing?.process ?? '';
  final surfaceAreaController =
      TextEditingController(text: existing?.surfaceArea ?? '');
  final micronController = TextEditingController(text: existing?.micron ?? '');
  final descController =
      TextEditingController(text: existing?.description ?? '');

  List<PlatingProcessOption> processes = List.of(kDefaultPlatingProcesses);
  bool fetchedProcesses = false;
  String? validationError;

  final initialName = nameController.text;
  final initialWeight = weightController.text;
  final initialProcess = selectedProcess;
  final initialArea = surfaceAreaController.text;
  final initialMicron = micronController.text;
  final initialDesc = descController.text;
  final initialType = itemType;
  final initialUnit = unitFormat;

  await showWarehouseBottomSheet<void>(
    context: context,
    hasUnsavedChanges: () =>
        nameController.text != initialName ||
        weightController.text != initialWeight ||
        selectedProcess != initialProcess ||
        surfaceAreaController.text != initialArea ||
        micronController.text != initialMicron ||
        descController.text != initialDesc ||
        itemType != initialType ||
        unitFormat != initialUnit,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          if (!fetchedProcesses && sl.isRegistered<GetPlatingProcesses>()) {
            fetchedProcesses = true;
            sl<GetPlatingProcesses>()(const NoParams()).then((res) {
              res.fold(
                onFailure: (_) {},
                onSuccess: (loaded) {
                  if (loaded.isNotEmpty && modalContext.mounted) {
                    setModalState(() => processes = loaded);
                  }
                },
              );
            });
          }

          final dropdownProcesses = <PlatingProcessOption>[
            ...processes,
            if (selectedProcess.isNotEmpty &&
                !processes.any((p) => p.value == selectedProcess))
              PlatingProcessOption(
                value: selectedProcess,
                label: selectedProcess,
              ),
          ];
          final dropdownValue =
              selectedProcess.isNotEmpty ? selectedProcess : null;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WarehouseSheetHeader(
                  title: existing == null
                      ? 'Add Catalog Item'
                      : 'Edit Catalog Item',
                  onClose: () => Navigator.of(sheetContext).maybePop(),
                ),
                const SizedBox(height: 12),
                      SegmentedFilterBar<ItemType>(
                        selected: itemType,
                        onSelected: (type) => setModalState(() {
                          itemType = type;
                          validationError = null;
                        }),
                        items: const [
                          FilterSegmentItem(
                            value: ItemType.customer,
                            label: 'Customer Item',
                          ),
                          FilterSegmentItem(
                            value: ItemType.supplier,
                            label: 'Supplier (PI)',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        style: AppTypography.searchInput,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                          hintText: 'Item name (e.g. LED Housing)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (itemType == ItemType.customer) ...[
                        TextField(
                          controller: weightController,
                          style: AppTypography.searchInput,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            isDense: true,
                            labelText: 'Weight (gm) (optional)',
                            hintText: 'e.g. 100',
                            suffixText: 'gm',
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: dropdownValue,
                          isExpanded: true,
                          style: AppTypography.searchInput.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            isDense: true,
                            labelText: 'Plating Process *',
                            hintText: 'Select plating process',
                          ),
                          items: dropdownProcesses
                              .map(
                                (p) => DropdownMenuItem<String>(
                                  value: p.value,
                                  child: Text(
                                    p.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            setModalState(() {
                              selectedProcess = val ?? '';
                              validationError = null;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: surfaceAreaController,
                                style: AppTypography.searchInput,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.background,
                                  isDense: true,
                                  labelText: 'Surface Area (mm²)',
                                  hintText: 'Optional',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: micronController,
                                style: AppTypography.searchInput,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.background,
                                  isDense: true,
                                  labelText: 'Micron',
                                  hintText: 'Optional',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        DropdownButtonFormField<String>(
                          initialValue: unitFormat,
                          style: AppTypography.searchInput.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                            isDense: true,
                            labelText: 'Unit Format',
                          ),
                          items: kSupplierUnitFormats
                              .map(
                                (u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => unitFormat = val);
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: descController,
                        maxLines: 2,
                        style: AppTypography.searchInput,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                          hintText: 'Description (optional)',
                        ),
                      ),
                      if (validationError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          validationError!,
                          style: AppTypography.meta.copyWith(
                            color: AppColors.critical,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: SecondaryActionButton(
                              label: 'Cancel',
                              onPressed: () =>
                                  Navigator.of(sheetContext).maybePop(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PrimaryActionButton(
                              label:
                                  existing == null ? 'Create Item' : 'Save Item',
                              onPressed: () {
                                if (nameController.text.trim().isEmpty) {
                                  setModalState(() {
                                    validationError = 'Item name is required.';
                                  });
                                  return;
                                }
                                if (itemType == ItemType.customer &&
                                    selectedProcess.trim().isEmpty) {
                                  setModalState(() {
                                    validationError =
                                        'Please select a plating process.';
                                  });
                                  return;
                                }
                                final weight = double.tryParse(
                                      weightController.text.trim(),
                                    ) ??
                                    0.0;
                                if (existing == null) {
                                  catalogBloc.add(
                                    CatalogItemCreated(
                                      name: nameController.text,
                                      itemType: itemType,
                                      weight: weight,
                                      description: descController.text,
                                      process: selectedProcess,
                                      surfaceArea: surfaceAreaController.text,
                                      micron: micronController.text,
                                      unitFormat: unitFormat,
                                    ),
                                  );
                                } else {
                                  catalogBloc.add(
                                    CatalogItemUpdated(
                                      id: existing.id,
                                      name: nameController.text,
                                      itemType: itemType,
                                      weight: weight,
                                      description: descController.text,
                                      process: selectedProcess,
                                      surfaceArea: surfaceAreaController.text,
                                      micron: micronController.text,
                                      unitFormat: unitFormat,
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
          );
        },
      );
    },
  );
}
