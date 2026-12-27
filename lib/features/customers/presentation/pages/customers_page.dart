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
  });

  final VoidCallback onDataMutated;

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final _searchController = TextEditingController();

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
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          onPressed: () => showCustomerFormSheet(context),
          icon: const AppLucideIcon(LucideGlyph.plus, size: 18, color: Colors.white),
          label: Text(
            'Add Party',
            style: AppTypography.button.copyWith(color: Colors.white),
          ),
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
                final filtered = state.filteredCustomers;

                return Column(
                  children: [
                    WarehouseDarkAppBar(
                      padding: const EdgeInsets.fromLTRB(12, 12, 20, 20),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Parties', style: AppTypography.screenTitle),
                                Text(
                                  '${state.customers.length} parties · Customer & Supplier',
                                  style: AppTypography.appBarSubtitle,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
  PartyType partyType = existing?.partyType ?? PartyType.customer;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  final emailCtrl = TextEditingController(text: existing?.email ?? '');
  final selectedIds = <int>{
    if (existing != null) ...existing.items.map((i) => i.id),
  };
  final initialType = partyType;
  final initialName = nameCtrl.text;
  final initialPhone = phoneCtrl.text;
  final initialEmail = emailCtrl.text;
  final initialIds = Set<int>.from(selectedIds);

  await showWarehouseBottomSheet<void>(
    context: context,
    hasUnsavedChanges: () =>
        partyType != initialType ||
        nameCtrl.text != initialName ||
        phoneCtrl.text != initialPhone ||
        emailCtrl.text != initialEmail ||
        selectedIds.length != initialIds.length ||
        !selectedIds.containsAll(initialIds),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (modalContext, setModalState) {
          final targetItemType = partyType == PartyType.supplier
              ? ItemType.supplier
              : ItemType.customer;
          final matchingItems = catalogItems
              .where((item) => item.itemType == targetItemType)
              .toList();

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WarehouseSheetHeader(
                  title: existing == null ? 'Add Party' : 'Edit Party',
                  onClose: () => Navigator.of(sheetContext).maybePop(),
                ),
                const SizedBox(height: 12),
                      SegmentedFilterBar<PartyType>(
                        selected: partyType,
                        onSelected: (type) {
                          setModalState(() {
                            partyType = type;
                            final validIds = catalogItems
                                .where((it) =>
                                    it.itemType ==
                                    (type == PartyType.supplier
                                        ? ItemType.supplier
                                        : ItemType.customer))
                                .map((it) => it.id)
                                .toSet();
                            selectedIds.removeWhere((id) => !validIds.contains(id));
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
                        controller: nameCtrl,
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
                        controller: phoneCtrl,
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
                        controller: emailCtrl,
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
                      Text(
                        'Assigned ${partyType.label} Items',
                        style: AppTypography.fieldLabel,
                      ),
                      const SizedBox(height: 8),
                      if (matchingItems.isEmpty)
                        Text(
                          'No ${partyType.label.toLowerCase()} items available yet.',
                          style: AppTypography.meta,
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: matchingItems.map((CatalogItem item) {
                            final selected = selectedIds.contains(item.id);
                            return FilterChip(
                              label: Text(item.name),
                              selected: selected,
                              selectedColor: AppColors.primaryTint,
                              checkmarkColor: AppColors.primary,
                              onSelected: (val) {
                                setModalState(() {
                                  if (val) {
                                    selectedIds.add(item.id);
                                  } else {
                                    selectedIds.remove(item.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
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
                              label: existing == null ? 'Create' : 'Save',
                              onPressed: () {
                                if (existing == null) {
                                  customerBloc.add(
                                    CustomerCreated(
                                      name: nameCtrl.text,
                                      partyType: partyType,
                                      phone: phoneCtrl.text,
                                      email: emailCtrl.text,
                                      itemIds: selectedIds.toList(),
                                    ),
                                  );
                                } else {
                                  customerBloc.add(
                                    CustomerUpdated(
                                      id: existing.id,
                                      name: nameCtrl.text,
                                      partyType: partyType,
                                      phone: phoneCtrl.text,
                                      email: emailCtrl.text,
                                      itemIds: selectedIds.toList(),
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
