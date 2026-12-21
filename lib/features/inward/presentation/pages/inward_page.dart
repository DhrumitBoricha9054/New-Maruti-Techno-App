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
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';

class InwardPage extends StatefulWidget {
  const InwardPage({
    super.key,
    required this.hubName,
    required this.onDataMutated,
  });

  final String hubName;
  final VoidCallback onDataMutated;

  @override
  State<InwardPage> createState() => _InwardPageState();
}

class _InwardPageState extends State<InwardPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openScanner() async {
    final scanned = await showQuickScannerSheet(
      context,
      title: 'Scan PO Barcode',
      quickCodes: const [
        (code: 'INW-2040', label: 'Osram Opto Supply'),
        (code: 'INW-2038', label: 'Cree Commercial Lighting'),
        (code: 'INW-2041', label: 'MeanWell Distribution'),
      ],
    );
    if (scanned != null && mounted) {
      _searchController.text = scanned;
      context.read<InwardBloc>().add(InwardSearchChanged(scanned));
    }
  }

  Future<void> _confirmVerifyQc(InwardReceipt receipt) async {
    final confirmed = await showWarehouseConfirmDialog(
      context,
      title: 'Verify ${receipt.id} QC?',
      subtitle: '${receipt.supplierName}, +${receipt.quantity} units',
      confirmLabel: 'Verify QC',
    );
    if (confirmed && mounted) {
      context.read<InwardBloc>().add(InwardQcVerifyRequested(receipt.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<InwardBloc, InwardState>(
          listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
          listener: (context, state) {
            if (state.bannerTitle != null) {
              showWarehouseSuccessBanner(
                context,
                title: state.bannerTitle!,
                subtitle: 'Inventory dock synced',
              );
              widget.onDataMutated();
            }
          },
        ),
        BlocListener<InwardBloc, InwardState>(
          listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
          listener: (context, state) {
            if (state.errorMessage != null) {
              showWarehouseAlertBanner(
                context,
                title: 'Inward Alert',
                subtitle: state.errorMessage!,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<InwardBloc, InwardState>(
        builder: (context, state) {
        final filtered = state.filteredReceipts;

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
                      Text('Inward receipts', style: AppTypography.screenTitle),
                      const SizedBox(height: 2),
                      Text(
                        '${state.pendingCount} pending QC, ${widget.hubName}',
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
              hintText: 'Search PO or supplier',
              onChanged: (q) =>
                  context.read<InwardBloc>().add(InwardSearchChanged(q)),
              onClear: () =>
                  context.read<InwardBloc>().add(const InwardSearchChanged('')),
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedFilterBar<InwardFilter>(
              selected: state.filter,
              onSelected: (f) =>
                  context.read<InwardBloc>().add(InwardFilterChanged(f)),
              items: [
                FilterSegmentItem(
                  value: InwardFilter.all,
                  label: 'All ${state.receipts.length}',
                ),
                FilterSegmentItem(
                  value: InwardFilter.pendingQc,
                  label: 'Pending QC ${state.pendingCount}',
                ),
                FilterSegmentItem(
                  value: InwardFilter.received,
                  label: 'Received ${state.receivedCount}',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.status == InwardLoadStatus.loading && state.receipts.isEmpty)
              const WarehouseListSkeleton(showActionButton: true)
            else if (state.status == InwardLoadStatus.failure)
              WarehouseErrorCard(
                title: 'Could not load receipts',
                onRetry: () =>
                    context.read<InwardBloc>().add(const InwardReceiptsLoaded()),
              )
            else if (filtered.isEmpty)
              WarehouseEmptyCard(
                title: 'No receipts found',
                subtitle: 'Try another PO or supplier.',
                actionLabel: 'Clear search',
                onAction: () {
                  _searchController.clear();
                  context.read<InwardBloc>()
                    ..add(const InwardSearchChanged(''))
                    ..add(const InwardFilterChanged(InwardFilter.all));
                },
              )
            else
              ...List.generate(filtered.length, (index) {
                final receipt = filtered[index];
                final isPending = receipt.status == InwardStatus.pendingQc;
                final isBusy = state.activeActionId == receipt.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: WarehouseCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isPending
                                    ? AppColors.warningTint
                                    : AppColors.successTint,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              alignment: Alignment.center,
                              child: UseAnimationIcon(
                                type: isPending
                                    ? UseAnimType.box
                                    : UseAnimType.checkCircle,
                                size: 22,
                                color: isPending
                                    ? AppColors.warning
                                    : AppColors.success,
                                triggerKey: receipt.status,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    receipt.supplierName,
                                    style: AppTypography.cardTitle,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${receipt.id} · ${receipt.dock}',
                                    style: AppTypography.meta,
                                  ),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: isPending ? 'Pending QC' : 'Received',
                              tone: isPending
                                  ? StatusTone.warning
                                  : StatusTone.success,
                              animType: isPending
                                  ? UseAnimType.clock
                                  : UseAnimType.checkmark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                receipt.itemName,
                                style: AppTypography.bodyMuted,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '+${receipt.quantity}',
                              style: AppTypography.screenTitle,
                            ),
                          ],
                        ),
                        if (isPending) ...[
                          const SizedBox(height: 14),
                          PrimaryActionButton(
                            label: 'Verify QC',
                            icon: Icons.verified_user_outlined,
                            isLoading: isBusy,
                            onPressed: () => _confirmVerifyQc(receipt),
                          ),
                        ],
                      ],
                    ),
                  )
                      .animate(key: ValueKey('${receipt.id}-${receipt.status}'))
                      .fadeIn(delay: (index * 45).ms, duration: 280.ms)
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

/// Modal form triggered by the `+ Receive` FAB on the Inward screen.
Future<void> showReceiveReceiptSheet(BuildContext context) async {
  final supplierController = TextEditingController();
  final itemController = TextEditingController();
  final qtyController = TextEditingController(text: '100');
  final dockController = TextEditingController(text: 'Dock 2');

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
              Text('Log Inward Receipt', style: AppTypography.sectionTitle),
              const SizedBox(height: 14),
              TextField(
                controller: supplierController,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: AppColors.background,
                  hintText: 'Supplier (e.g. Osram Opto Supply)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: itemController,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: AppColors.background,
                  hintText: 'Item description',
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
                        hintText: 'Quantity',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: dockController,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: AppColors.background,
                        hintText: 'Dock',
                      ),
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
                      label: 'Receive PO',
                      onPressed: () {
                        final qty = int.tryParse(qtyController.text) ?? 0;
                        context.read<InwardBloc>().add(
                              InwardReceiptCreated(
                                supplierName: supplierController.text,
                                itemName: itemController.text,
                                quantity: qty,
                                dock: dockController.text,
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
}
