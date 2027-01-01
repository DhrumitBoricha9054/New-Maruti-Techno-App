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
import 'package:flutter_application_1/core/widgets/swipe_action_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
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
    this.onOpenProfile,
  });

  final String hubName;
  final VoidCallback onDataMutated;
  final VoidCallback? onOpenProfile;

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
    final isPushed = !(ModalRoute.of(context)?.isFirst ?? true);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: isPushed
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FloatingActionButton(
                backgroundColor: AppColors.accentOrange,
                foregroundColor: Colors.white,
                elevation: 4,
                onPressed: () => showAddSkuSheet(context),
                child: const AppLucideIcon(
                  LucideGlyph.plus,
                  size: 22,
                  color: Colors.white,
                ),
              ),
            )
          : null,
      body: MultiBlocListener(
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
                if (isPushed)
                  WarehouseSubPageHeader(
                    title: 'Item catalog',
                    subtitle: '${state.items.length} items · ${widget.hubName}',
                    onOpenProfile: widget.onOpenProfile,
                  )
                else
                  WarehouseTabHeader(
                    title: 'Item catalog',
                    subtitle: '${state.items.length} items · ${widget.hubName}',
                    onOpenProfile: widget.onOpenProfile,
                    onLogoTap: () => context
                        .read<CatalogBloc>()
                        .add(const CatalogItemsLoaded()),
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
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      10,
                      AppSpacing.lg,
                      MediaQuery.paddingOf(context).bottom + 104,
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
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: SwipeActionCard(
                              enabled: !item.isSystem,
                              onEdit: () =>
                                  showAddSkuSheet(context, existing: item),
                              onDelete: () async {
                                final catalogBloc = context.read<CatalogBloc>();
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
                              child: WarehouseCard(
                                onTap: () => _openItemActions(item),
                                padding: const EdgeInsets.all(15),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: item.isSupplier
                                          ? AppColors.warningTint
                                          : AppColors.primaryTint,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.center,
                                    child: AppLucideIcon(
                                      LucideGlyph.boxes,
                                      color: item.isSupplier
                                          ? AppColors.warning
                                          : AppColors.accentOrange,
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
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              AppTypography.cardTitle.copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.itemType.label} · #${item.id}',
                                          style: AppTypography.meta.copyWith(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textSecondary,
                                          ),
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
  final bodyKey = GlobalKey<_CatalogItemFormSheetBodyState>();

  await showWarehouseBottomSheet<void>(
    context: context,
    hasUnsavedChanges: () => bodyKey.currentState?.hasUnsavedChanges ?? false,
    builder: (sheetContext) {
      return _CatalogItemFormSheetBody(
        key: bodyKey,
        existing: existing,
        onClose: () => Navigator.of(sheetContext).maybePop(),
        onSubmit: ({
          required ItemType itemType,
          required String name,
          required double weight,
          required String description,
          required String process,
          required String surfaceArea,
          required String micron,
          required String unitFormat,
        }) {
          if (existing == null) {
            catalogBloc.add(
              CatalogItemCreated(
                name: name,
                itemType: itemType,
                weight: weight,
                description: description,
                process: process,
                surfaceArea: surfaceArea,
                micron: micron,
                unitFormat: unitFormat,
              ),
            );
          } else {
            catalogBloc.add(
              CatalogItemUpdated(
                id: existing.id,
                name: name,
                itemType: itemType,
                weight: weight,
                description: description,
                process: process,
                surfaceArea: surfaceArea,
                micron: micron,
                unitFormat: unitFormat,
              ),
            );
          }
          Navigator.of(sheetContext).pop();
        },
      );
    },
  );
}

class _CatalogItemFormSheetBody extends StatefulWidget {
  const _CatalogItemFormSheetBody({
    super.key,
    this.existing,
    required this.onClose,
    required this.onSubmit,
  });

  final CatalogItem? existing;
  final VoidCallback onClose;
  final void Function({
    required ItemType itemType,
    required String name,
    required double weight,
    required String description,
    required String process,
    required String surfaceArea,
    required String micron,
    required String unitFormat,
  }) onSubmit;

  @override
  State<_CatalogItemFormSheetBody> createState() =>
      _CatalogItemFormSheetBodyState();
}

class _CatalogItemFormSheetBodyState extends State<_CatalogItemFormSheetBody> {
  late ItemType _itemType;
  late String _unitFormat;
  late String _selectedProcess;
  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _surfaceAreaController;
  late final TextEditingController _micronController;
  late final TextEditingController _descController;

  late final String _initialName;
  late final String _initialWeight;
  late final String _initialProcess;
  late final String _initialArea;
  late final String _initialMicron;
  late final String _initialDesc;
  late final ItemType _initialType;
  late final String _initialUnit;

  List<PlatingProcessOption> _processes = List.of(kDefaultPlatingProcesses);
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _itemType = existing?.itemType ?? ItemType.customer;
    _unitFormat = kSupplierUnitFormats.contains(existing?.unitFormat)
        ? existing!.unitFormat
        : 'PCS';
    _selectedProcess = existing?.process ?? '';
    _nameController = TextEditingController(text: existing?.name ?? '');
    _weightController = TextEditingController(
      text: existing != null && existing.weight > 0
          ? StockModeX.formatDecimal(existing.weight)
          : '',
    );
    _surfaceAreaController =
        TextEditingController(text: existing?.surfaceArea ?? '');
    _micronController = TextEditingController(text: existing?.micron ?? '');
    _descController = TextEditingController(text: existing?.description ?? '');

    _initialName = _nameController.text;
    _initialWeight = _weightController.text;
    _initialProcess = _selectedProcess;
    _initialArea = _surfaceAreaController.text;
    _initialMicron = _micronController.text;
    _initialDesc = _descController.text;
    _initialType = _itemType;
    _initialUnit = _unitFormat;

    if (sl.isRegistered<GetPlatingProcesses>()) {
      sl<GetPlatingProcesses>()(const NoParams()).then((res) {
        res.fold(
          onFailure: (_) {},
          onSuccess: (loaded) {
            if (loaded.isNotEmpty && mounted) {
              setState(() => _processes = loaded);
            }
          },
        );
      });
    }
  }

  bool get hasUnsavedChanges =>
      _nameController.text != _initialName ||
      _weightController.text != _initialWeight ||
      _selectedProcess != _initialProcess ||
      _surfaceAreaController.text != _initialArea ||
      _micronController.text != _initialMicron ||
      _descController.text != _initialDesc ||
      _itemType != _initialType ||
      _unitFormat != _initialUnit;

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _surfaceAreaController.dispose();
    _micronController.dispose();
    _descController.dispose();
    super.dispose();
  }

  double? _resolveDensity(List<PlatingProcessOption> list) {
    if (_selectedProcess.trim().isEmpty) return null;
    final key = _selectedProcess.trim().toLowerCase();
    for (final p in list) {
      if (p.value.trim().toLowerCase() == key ||
          p.label.trim().toLowerCase() == key) {
        if (p.density != null) return p.density;
      }
    }
    // Fallback density mapping per MOBILE_API_MASTER_COMPLETE.md
    if (key.contains('barrel') || key.contains('beral') || key.contains('zinc')) {
      return null;
    }
    if (key.contains('nickel')) return 9.00;
    if (key.contains('copper')) return 9.00;
    if (key.contains('tin')) return 9.50;
    if (key.contains('silver')) return 10.50;
    return null;
  }

  static String _trimZeroDecimals(double value, int maxDecimals) {
    final fixed = value.toStringAsFixed(maxDecimals);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final isSystemLocked = widget.existing?.isSystem ?? false;
    final dropdownProcesses = <PlatingProcessOption>[
      ..._processes,
      if (_selectedProcess.isNotEmpty &&
          !_processes.any((p) => p.value == _selectedProcess))
        PlatingProcessOption(
          value: _selectedProcess,
          label: _selectedProcess,
          density: _resolveDensity(_processes),
        ),
    ];
    final dropdownValue =
        _selectedProcess.isNotEmpty ? _selectedProcess : null;

    final areaMm2 = double.tryParse(_surfaceAreaController.text.trim());
    final micronVal = double.tryParse(_micronController.text.trim());
    final density = _resolveDensity(dropdownProcesses);
    final cm2 = (areaMm2 != null && areaMm2 > 0) ? areaMm2 / 100.0 : null;
    final micronFactor =
        (micronVal != null && micronVal > 0) ? micronVal / 10000.0 : null;
    final calculatedCoating =
        (cm2 != null && micronFactor != null && density != null)
            ? double.parse(
                (cm2 * micronFactor * density).toStringAsFixed(6),
              )
            : null;

    final cm2Text = cm2 != null ? _trimZeroDecimals(cm2, 4) : '—';
    final micronFactorText =
        micronFactor != null ? micronFactor.toStringAsFixed(4) : '—';
    final densityText = density != null ? density.toStringAsFixed(2) : '—';
    final calcText = calculatedCoating != null
        ? '${calculatedCoating.toStringAsFixed(6)} g/pcs'
        : 'Not available';

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WarehouseSheetHeader(
            title: widget.existing == null ? 'Add Item' : 'Edit Item',
            onClose: widget.onClose,
          ),
          const SizedBox(height: 12),
          Text('Item Type', style: AppTypography.fieldLabel),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ItemTypeRadioCard(
                  label: 'Customer Item',
                  selected: _itemType == ItemType.customer,
                  enabled: !isSystemLocked,
                  onTap: () => setState(() {
                    _itemType = ItemType.customer;
                    _validationError = null;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ItemTypeRadioCard(
                  label: 'Supplier Item',
                  selected: _itemType == ItemType.supplier,
                  enabled: !isSystemLocked,
                  onTap: () => setState(() {
                    _itemType = ItemType.supplier;
                    _validationError = null;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Item Name', style: AppTypography.fieldLabel),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            enabled: !isSystemLocked,
            style: AppTypography.searchInput,
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              isDense: true,
              hintText: 'e.g. LED Housing',
            ),
          ),
          const SizedBox(height: 12),
          if (_itemType == ItemType.customer) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Process *', style: AppTypography.fieldLabel),
                      const SizedBox(height: 6),
                      WarehouseSearchableDropdown<String>(
                        compact: true,
                        value: dropdownValue,
                        hintText: 'Select process...',
                        sheetTitle: 'Plating Process',
                        searchHint: 'Search plating process...',
                        icon: LucideGlyph.zap,
                        allowClear: _selectedProcess.isNotEmpty,
                        options: dropdownProcesses
                            .map(
                              (p) => SearchableDropdownOption<String>(
                                value: p.value,
                                label: p.label,
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedProcess = val ?? '';
                            _validationError = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Surface Area (mm²) (optional)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _surfaceAreaController,
                        onChanged: (_) => setState(() {}),
                        style: AppTypography.searchInput,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                          hintText: 'e.g. 789',
                          suffixText: 'mm²',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Micron (optional)',
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _micronController,
                        onChanged: (_) => setState(() {}),
                        style: AppTypography.searchInput,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          isDense: true,
                          hintText: 'e.g. 8',
                          suffixText: 'µm',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calculated Value / pcs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 46,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        alignment: Alignment.centerRight,
                        child: Text(
                          calcText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.cardTitle.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: calculatedCoating != null
                                ? AppColors.accentOrange
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: AppTypography.meta.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
                children: [
                  const TextSpan(text: 'CM²: '),
                  TextSpan(
                    text: cm2Text,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOrange,
                    ),
                  ),
                  const TextSpan(text: '  ·  .000X: '),
                  TextSpan(
                    text: micronFactorText,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOrange,
                    ),
                  ),
                  const TextSpan(text: '  ·  Density: '),
                  TextSpan(
                    text: densityText,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOrange,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('Weight (optional)', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            TextField(
              controller: _weightController,
              style: AppTypography.searchInput,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                filled: true,
                fillColor: AppColors.background,
                isDense: true,
                hintText: 'e.g. 231',
                suffixText: 'gm',
              ),
            ),
          ] else ...[
            Text('Format / Unit', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            WarehouseSearchableDropdown<String>(
              compact: true,
              enabled: !isSystemLocked,
              value: _unitFormat,
              hintText: 'Unit Format',
              sheetTitle: 'Format / Unit',
              searchHint: 'Search unit format...',
              icon: LucideGlyph.ruler,
              allowClear: false,
              options: kSupplierUnitFormats
                  .map(
                    (u) => SearchableDropdownOption<String>(
                      value: u,
                      label: u,
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _unitFormat = val);
                }
              },
            ),
            const SizedBox(height: 12),
            Text('Weight (optional)', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            TextField(
              controller: _weightController,
              style: AppTypography.searchInput,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                filled: true,
                fillColor: AppColors.background,
                isDense: true,
                hintText: 'e.g. 0.231',
                suffixText: 'kg',
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text('Description (optional)', style: AppTypography.fieldLabel),
          const SizedBox(height: 6),
          TextField(
            controller: _descController,
            maxLines: 3,
            style: AppTypography.searchInput,
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              isDense: true,
              hintText: 'Enter item description...',
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 8),
            Text(
              _validationError!,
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
                  onPressed: widget.onClose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryActionButton(
                  label: widget.existing == null ? 'Create Item' : 'Save Item',
                  onPressed: () {
                    if (_nameController.text.trim().isEmpty) {
                      setState(() {
                        _validationError = 'Item name is required.';
                      });
                      return;
                    }
                    if (_itemType == ItemType.customer &&
                        _selectedProcess.trim().isEmpty) {
                      setState(() {
                        _validationError = 'Please select a plating process.';
                      });
                      return;
                    }
                    final weight = double.tryParse(
                          _weightController.text.trim(),
                        ) ??
                        0.0;
                    widget.onSubmit(
                      itemType: _itemType,
                      name: _nameController.text,
                      weight: weight,
                      description: _descController.text,
                      process: _selectedProcess,
                      surfaceArea: _surfaceAreaController.text,
                      micron: _micronController.text,
                      unitFormat: _unitFormat,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemTypeRadioCard extends StatelessWidget {
  const _ItemTypeRadioCard({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: enabled ? onTap : null,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryTint : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.accentOrange : AppColors.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.accentOrange : AppColors.border,
                  width: 1.6,
                ),
                color: AppColors.surface,
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accentOrange,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.cardTitle.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.accentOrange
                      : (enabled
                          ? AppColors.textPrimary
                          : AppColors.textTertiary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
