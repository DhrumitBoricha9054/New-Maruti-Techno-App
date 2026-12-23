import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/status_pill.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_dark_header.dart';
import 'package:flutter_application_1/core/widgets/warehouse_search_bar.dart';
import 'package:flutter_application_1/core/widgets/warehouse_skeleton.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';

/// Customers management page (`/api/customers`) with assigned item multi-select.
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
            'Add Customer',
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
                  subtitle: 'Customers synced',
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
                  title: 'Customer Error',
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
                            Text('Customers', style: AppTypography.screenTitle),
                            Text(
                              '${state.customers.length} customers · Assigned items',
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
                      context.read<CustomerBloc>().add(const CustomersLoaded());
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
                          hintText: 'Search customer name, phone or email',
                          onChanged: (q) => context
                              .read<CustomerBloc>()
                              .add(CustomerSearchChanged(q)),
                          onClear: () => context
                              .read<CustomerBloc>()
                              .add(const CustomerSearchChanged('')),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (state.status == CustomerLoadStatus.loading &&
                            state.customers.isEmpty)
                          const WarehouseListSkeleton(showActionButton: false)
                        else if (state.status == CustomerLoadStatus.failure)
                          WarehouseErrorCard(
                            title: 'Could not load customers',
                            subtitle:
                                state.errorMessage ?? 'Check your connection.',
                            onRetry: () => context
                                .read<CustomerBloc>()
                                .add(const CustomersLoaded()),
                          )
                        else if (filtered.isEmpty)
                          WarehouseEmptyCard(
                            title: 'No customers found',
                            subtitle: 'Try another search or add a customer.',
                            actionLabel: 'Clear search',
                            onAction: () {
                              _searchController.clear();
                              context
                                  .read<CustomerBloc>()
                                  .add(const CustomerSearchChanged(''));
                            },
                          )
                        else
                          ...filtered.map(
                            (customer) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: WarehouseCard(
                                onTap: () => _openCustomerActions(customer),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: const BoxDecoration(
                                            color: AppColors.primaryTint,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: const AppLucideIcon(
                                            LucideGlyph.user,
                                            size: 20,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                customer.name,
                                                style: AppTypography.cardTitle,
                                              ),
                                              if (customer.phone.isNotEmpty ||
                                                  customer.email.isNotEmpty)
                                                Text(
                                                  [
                                                    if (customer.phone.isNotEmpty)
                                                      customer.phone,
                                                    if (customer.email.isNotEmpty)
                                                      customer.email,
                                                  ].join(' · '),
                                                  style: AppTypography.meta,
                                                ),
                                            ],
                                          ),
                                        ),
                                        StatusPill(
                                          label:
                                              '${customer.items.length} items',
                                          tone: customer.items.isEmpty
                                              ? StatusTone.neutral
                                              : StatusTone.info,
                                        ),
                                      ],
                                    ),
                                    if (customer.items.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: customer.items
                                            .map(
                                              (item) => Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.background,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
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

  void _openCustomerActions(Customer customer) {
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
                Text(customer.name, style: AppTypography.sectionTitle),
                const SizedBox(height: 4),
                Text(
                  '${customer.items.length} assigned items',
                  style: AppTypography.meta,
                ),
                const SizedBox(height: 16),
                PrimaryActionButton(
                  label: 'Edit Customer & Items',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    showCustomerFormSheet(context, existing: customer);
                  },
                ),
                const SizedBox(height: 10),
                SecondaryActionButton(
                  label: 'Delete Customer',
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    final ok = await showWarehouseConfirmDialog(
                      context,
                      title: 'Delete ${customer.name}?',
                      subtitle:
                          'Blocked if this customer has inward or outward entries.',
                      confirmLabel: 'Delete',
                    );
                    if (ok && mounted) {
                      context
                          .read<CustomerBloc>()
                          .add(CustomerDeleted(customer.id));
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
}

Future<void> showCustomerFormSheet(
  BuildContext context, {
  Customer? existing,
}) async {
  final customerBloc = context.read<CustomerBloc>();
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  final emailCtrl = TextEditingController(text: existing?.email ?? '');
  final selectedIds = <int>{
    if (existing != null) ...existing.items.map((i) => i.id),
  };

  final catalogItems = context.read<CatalogBloc>().state.items;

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
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        existing == null ? 'Add Customer' : 'Edit Customer',
                        style: AppTypography.sectionTitle,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          hintText: 'Customer name',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          hintText: 'Phone (optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          hintText: 'Email (optional)',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('Assigned Items', style: AppTypography.fieldLabel),
                      const SizedBox(height: 8),
                      if (catalogItems.isEmpty)
                        Text(
                          'No catalog items loaded yet.',
                          style: AppTypography.meta,
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: catalogItems.map((CatalogItem item) {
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
                              onPressed: () => Navigator.of(sheetContext).pop(),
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
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
