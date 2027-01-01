import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:flutter_application_1/core/widgets/warehouse_searchable_dropdown.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';

/// Party management page (`/api/customers`) supporting customer & supplier parties.
class CustomersPage extends StatefulWidget {
  const CustomersPage({
    super.key,
    required this.onDataMutated,
    this.onOpenProfile,
  });

  final VoidCallback onDataMutated;
  final VoidCallback? onOpenProfile;

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final _searchController = TextEditingController();
  String _assignedItemsFilter = 'all';
  String _phoneFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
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
        floatingActionButton: PrimaryActionButton(
          expanded: false,
          height: 50,
          icon: LucideGlyph.plus,
          label: 'Add Party',
          onPressed: () => showCustomerFormSheet(context),
        ),
        body: SafeArea(
          top: false,
          maintainBottomViewPadding: true,
          child: MultiBlocListener(
            listeners: [
              BlocListener<CustomerBloc, CustomerState>(
                listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
                listener: (context, state) {
                  if (state.bannerTitle != null) {
                    showWarehouseSuccessBanner(
                      context,
                      title: state.bannerTitle!,
                      subtitle: 'Parties synced',
                    );
                    widget.onDataMutated();
                  }
                },
              ),
              BlocListener<CustomerBloc, CustomerState>(
                listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
                listener: (context, state) {
                  if (state.errorMessage != null) {
                    showWarehouseAlertBanner(
                      context,
                      title: 'Party Error',
                      subtitle: state.errorMessage!,
                    );
                  }
                },
              ),
            ],
            child: BlocBuilder<CustomerBloc, CustomerState>(
              builder: (context, state) {
                final filtered = state.filteredCustomers.where((party) {
                  if (_assignedItemsFilter == 'assigned' &&
                      party.items.isEmpty) {
                    return false;
                  }
                  if (_assignedItemsFilter == 'unassigned' &&
                      party.items.isNotEmpty) {
                    return false;
                  }
                  if (_phoneFilter == 'has_phone' &&
                      party.phone.trim().isEmpty) {
                    return false;
                  }
                  if (_phoneFilter == 'no_phone' &&
                      party.phone.trim().isNotEmpty) {
                    return false;
                  }
                  return true;
                }).toList();

                return Column(
                  children: [
                    WarehouseSubPageHeader(
                      title: 'Parties',
                      subtitle:
                          '${state.customers.length} parties · Customer & Supplier',
                      onOpenProfile: widget.onOpenProfile,
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async {
                          context
                              .read<CustomerBloc>()
                              .add(const CustomersLoaded());
                        },
                        child: ListView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            12,
                            AppSpacing.lg,
                            100,
                          ),
                          children: [
                            WarehouseSearchBar(
                              controller: _searchController,
                              hintText: 'Search party name, phone or email',
                              onChanged: (q) => context
                                  .read<CustomerBloc>()
                                  .add(CustomerSearchChanged(q)),
                              onClear: () => context
                                  .read<CustomerBloc>()
                                  .add(const CustomerSearchChanged('')),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SegmentedFilterBar<PartyFilter>(
                              selected: state.filter,
                              onSelected: (f) => context
                                  .read<CustomerBloc>()
                                  .add(CustomerFilterChanged(f)),
                              items: const [
                                FilterSegmentItem(
                                  value: PartyFilter.all,
                                  label: 'All',
                                ),
                                FilterSegmentItem(
                                  value: PartyFilter.customer,
                                  label: 'Customer',
                                ),
                                FilterSegmentItem(
                                  value: PartyFilter.supplier,
                                  label: 'Supplier',
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ASSIGNED ITEMS',
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      WarehouseSearchableDropdown<String>(
                                        compact: true,
                                        value: _assignedItemsFilter,
                                        hintText: 'All Parties',
                                        sheetTitle: 'Assigned Items',
                                        searchHint: 'Search filter...',
                                        icon: LucideGlyph.package,
                                        allowClear:
                                            _assignedItemsFilter != 'all',
                                        options: const [
                                          SearchableDropdownOption(
                                            value: 'all',
                                            label: 'All Parties',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'assigned',
                                            label: 'Has Assigned Items',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'unassigned',
                                            label: 'No Assigned Items',
                                          ),
                                        ],
                                        onChanged: (v) => setState(
                                          () =>
                                              _assignedItemsFilter = v ?? 'all',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'PHONE',
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      WarehouseSearchableDropdown<String>(
                                        compact: true,
                                        value: _phoneFilter,
                                        hintText: 'All',
                                        sheetTitle: 'Phone Filter',
                                        searchHint: 'Search...',
                                        icon: LucideGlyph.user,
                                        allowClear: _phoneFilter != 'all',
                                        options: const [
                                          SearchableDropdownOption(
                                            value: 'all',
                                            label: 'All',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'has_phone',
                                            label: 'Has Phone',
                                          ),
                                          SearchableDropdownOption(
                                            value: 'no_phone',
                                            label: 'No Phone',
                                          ),
                                        ],
                                        onChanged: (v) => setState(
                                          () => _phoneFilter = v ?? 'all',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (state.status == CustomerLoadStatus.loading &&
                                state.customers.isEmpty)
                              const WarehouseListSkeleton(
                                showActionButton: false,
                              )
                            else if (state.status == CustomerLoadStatus.failure)
                              WarehouseErrorCard(
                                title: 'Could not load parties',
                                subtitle:
                                    state.errorMessage ?? 'Check your connection.',
                                onRetry: () => context
                                    .read<CustomerBloc>()
                                    .add(const CustomersLoaded()),
                              )
                            else if (filtered.isEmpty)
                              WarehouseEmptyCard(
                                title: 'No parties found',
                                subtitle: 'Try another search or add a party.',
                                actionLabel: 'Clear search',
                                onAction: () {
                                  _searchController.clear();
                                  setState(() {
                                    _assignedItemsFilter = 'all';
                                    _phoneFilter = 'all';
                                  });
                                  context.read<CustomerBloc>()
                                    ..add(const CustomerSearchChanged(''))
                                    ..add(const CustomerFilterChanged(
                                      PartyFilter.all,
                                    ));
                                },
                              )
                            else
                              ...filtered.map(
                                (party) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: WarehouseCard(
                                    onTap: () => _openCustomerActions(party),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: party.isSupplier
                                                    ? AppColors.warningTint
                                                    : AppColors.primaryTint,
                                                shape: BoxShape.circle,
                                              ),
                                              alignment: Alignment.center,
                                              child: AppLucideIcon(
                                                LucideGlyph.user,
                                                size: 20,
                                                color: party.isSupplier
                                                    ? AppColors.warning
                                                    : AppColors.primary,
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
                                                          party.name,
                                                          style: AppTypography
                                                              .cardTitle,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      StatusPill(
                                                        label: party
                                                            .partyType.label,
                                                        tone: party.isSupplier
                                                            ? StatusTone.warning
                                                            : StatusTone.neutral,
                                                      ),
                                                    ],
                                                  ),
                                                  if (party.phone.isNotEmpty ||
                                                      party.email.isNotEmpty)
                                                    Text(
                                                      [
                                                        if (party
                                                            .phone.isNotEmpty)
                                                          party.phone,
                                                        if (party
                                                            .email.isNotEmpty)
                                                          party.email,
                                                      ].join(' · '),
                                                      style: AppTypography.meta,
                                                    ),
                                                ],
                                              ),
                                            ),
                                            StatusPill(
                                              label:
                                                  '${party.items.length} items',
                                              tone: party.items.isEmpty
                                                  ? StatusTone.neutral
                                                  : StatusTone.info,
                                            ),
                                          ],
                                        ),
                                        if (party.items.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: party.items
                                                .map(
                                                  (item) => Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          AppColors.background,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                    child: Text(
                                                      item.name,
                                                      style: AppTypography.meta,
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                        ],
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
          ),
        ),
      ),
    );
  }

  void _openCustomerActions(Customer party) {
    final customerBloc = context.read<CustomerBloc>();
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WarehouseSheetHeader(
              title: party.name,
              subtitle: '${party.items.length} assigned items',
              trailing: StatusPill(
                label: party.partyType.label,
                tone: party.isSupplier ? StatusTone.warning : StatusTone.info,
              ),
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            const SizedBox(height: 16),
            PrimaryActionButton(
              label: 'Edit Party & Items',
              onPressed: () {
                Navigator.of(sheetContext).pop();
                showCustomerFormSheet(context, existing: party);
              },
            ),
            const SizedBox(height: 10),
            SecondaryActionButton(
              label: 'Delete Party',
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                final ok = await showWarehouseConfirmDialog(
                  context,
                  title: 'Delete ${party.name}?',
                  subtitle:
                      'Blocked if referenced by inward, outward, or purchase entries.',
                  confirmLabel: 'Delete',
                );
                if (ok && mounted) {
                  customerBloc.add(CustomerDeleted(party.id));
                }
              },
            ),
          ],
        );
      },
    );
  }
}

Future<void> showCustomerFormSheet(
  BuildContext context, {
  Customer? existing,
}) async {
  final customerBloc = context.read<CustomerBloc>();
  final catalogItems = context.read<CatalogBloc>().state.items;
  final bodyKey = GlobalKey<_CustomerFormSheetBodyState>();

  await showWarehouseBottomSheet<void>(
    context: context,
    hasUnsavedChanges: () => bodyKey.currentState?.hasUnsavedChanges ?? false,
    builder: (sheetContext) {
      return _CustomerFormSheetBody(
        key: bodyKey,
        existing: existing,
        catalogItems: catalogItems,
        onClose: () => Navigator.of(sheetContext).maybePop(),
        onSubmit: ({
          required PartyType partyType,
          required String name,
          required String phone,
          required String email,
          required List<int> itemIds,
        }) {
          if (existing == null) {
            customerBloc.add(
              CustomerCreated(
                name: name,
                partyType: partyType,
                phone: phone,
                email: email,
                itemIds: itemIds,
              ),
            );
          } else {
            customerBloc.add(
              CustomerUpdated(
                id: existing.id,
                name: name,
                partyType: partyType,
                phone: phone,
                email: email,
                itemIds: itemIds,
              ),
            );
          }
          Navigator.of(sheetContext).pop();
        },
      );
    },
  );
}

class _CustomerFormSheetBody extends StatefulWidget {
  const _CustomerFormSheetBody({
    super.key,
    this.existing,
    required this.catalogItems,
    required this.onClose,
    required this.onSubmit,
  });

  final Customer? existing;
  final List<CatalogItem> catalogItems;
  final VoidCallback onClose;
  final void Function({
    required PartyType partyType,
    required String name,
    required String phone,
    required String email,
    required List<int> itemIds,
  }) onSubmit;

  @override
  State<_CustomerFormSheetBody> createState() => _CustomerFormSheetBodyState();
}

class _CustomerFormSheetBodyState extends State<_CustomerFormSheetBody> {
  late PartyType _partyType;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _itemSearchCtrl;
  late final Set<int> _selectedIds;
  late final PartyType _initialType;
  late final String _initialName;
  late final String _initialPhone;
  late final String _initialEmail;
  late final Set<int> _initialIds;
  String _itemQuery = '';

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _partyType = existing?.partyType ?? PartyType.customer;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    _emailCtrl = TextEditingController(text: existing?.email ?? '');
    _itemSearchCtrl = TextEditingController();
    _selectedIds = <int>{
      if (existing != null) ...existing.items.map((i) => i.id),
    };
    _initialType = _partyType;
    _initialName = _nameCtrl.text;
    _initialPhone = _phoneCtrl.text;
    _initialEmail = _emailCtrl.text;
    _initialIds = Set<int>.from(_selectedIds);
  }

  bool get hasUnsavedChanges =>
      _partyType != _initialType ||
      _nameCtrl.text != _initialName ||
      _phoneCtrl.text != _initialPhone ||
      _emailCtrl.text != _initialEmail ||
      _selectedIds.length != _initialIds.length ||
      !_selectedIds.containsAll(_initialIds);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _itemSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targetItemType = _partyType == PartyType.supplier
        ? ItemType.supplier
        : ItemType.customer;
    final matchingItems = widget.catalogItems
        .where((item) => item.itemType == targetItemType)
        .toList();
    final filteredItems = _itemQuery.isEmpty
        ? matchingItems
        : matchingItems
            .where(
              (it) =>
                  it.name.toLowerCase().contains(_itemQuery) ||
                  it.weight.toStringAsFixed(3).contains(_itemQuery),
            )
            .toList();

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WarehouseSheetHeader(
            title: widget.existing == null ? 'Add Party' : 'Edit Party',
            onClose: widget.onClose,
          ),
          const SizedBox(height: 12),
          SegmentedFilterBar<PartyType>(
            selected: _partyType,
            onSelected: (type) {
              setState(() {
                _partyType = type;
                final validIds = widget.catalogItems
                    .where((it) =>
                        it.itemType ==
                        (type == PartyType.supplier
                            ? ItemType.supplier
                            : ItemType.customer))
                    .map((it) => it.id)
                    .toSet();
                _selectedIds.removeWhere((id) => !validIds.contains(id));
              });
            },
            items: const [
              FilterSegmentItem(
                value: PartyType.customer,
                label: 'Customer',
              ),
              FilterSegmentItem(
                value: PartyType.supplier,
                label: 'Supplier',
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            style: AppTypography.searchInput,
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              isDense: true,
              hintText: 'Party name',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            style: AppTypography.searchInput,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              isDense: true,
              hintText: 'Phone (optional)',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _emailCtrl,
            style: AppTypography.searchInput,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              isDense: true,
              hintText: 'Email (optional)',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Select ${_partyType.label} Items (${_selectedIds.length} selected)',
                  style: AppTypography.fieldLabel,
                ),
              ),
              _ItemBulkActionPill(
                label: 'Select all',
                onTap: matchingItems.isEmpty
                    ? null
                    : () => setState(() {
                          _selectedIds.addAll(matchingItems.map((e) => e.id));
                        }),
              ),
              const SizedBox(width: 6),
              _ItemBulkActionPill(
                label: 'Clear',
                onTap: _selectedIds.isEmpty
                    ? null
                    : () => setState(_selectedIds.clear),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const AppLucideIcon(
                  LucideGlyph.search,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _itemSearchCtrl,
                    onChanged: (v) => setState(
                      () => _itemQuery = v.trim().toLowerCase(),
                    ),
                    textAlignVertical: TextAlignVertical.center,
                    style: AppTypography.searchInput.copyWith(fontSize: 12.5),
                    decoration: const InputDecoration(
                      isDense: true,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      hintText: 'Filter items by name or weight...',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                if (_itemQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _itemSearchCtrl.clear();
                      setState(() => _itemQuery = '');
                    },
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (filteredItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                matchingItems.isEmpty
                    ? 'No ${_partyType.label.toLowerCase()} items available yet.'
                    : 'No matching items found.',
                style: AppTypography.meta,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filteredItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final item = filteredItems[idx];
                  final selected = _selectedIds.contains(item.id);
                  final unitLabel = item.isSupplier
                      ? item.unitFormat
                      : '${item.weight.toStringAsFixed(3)} gm';
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedIds.remove(item.id);
                        } else {
                          _selectedIds.add(item.id);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            selected ? AppColors.primaryTint : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppColors.accentOrange
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.accentOrange
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: selected
                                    ? AppColors.accentOrange
                                    : AppColors.border,
                                width: 1.4,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: selected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.name,
                              softWrap: true,
                              style: AppTypography.cardTitle.copyWith(
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            unitLabel,
                            style: AppTypography.meta.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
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
                  label: widget.existing == null ? 'Create' : 'Save',
                  onPressed: () => widget.onSubmit(
                    partyType: _partyType,
                    name: _nameCtrl.text,
                    phone: _phoneCtrl.text,
                    email: _emailCtrl.text,
                    itemIds: _selectedIds.toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemBulkActionPill extends StatelessWidget {
  const _ItemBulkActionPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: AppTypography.badge.copyWith(
            fontSize: 11,
            color: onTap == null ? AppColors.textTertiary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
