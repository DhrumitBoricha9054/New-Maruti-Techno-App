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
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';

class OutwardPage extends StatefulWidget {
  const OutwardPage({
    super.key,
    required this.hubName,
    required this.onDataMutated,
  });

  final String hubName;
  final VoidCallback onDataMutated;

  @override
  State<OutwardPage> createState() => _OutwardPageState();
}

class _OutwardPageState extends State<OutwardPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openScanner() async {
    final scanned = await showQuickScannerSheet(
      context,
      title: 'Scan Order Waybill',
      quickCodes: const [
        (code: 'OUT-8834', label: 'Meridian Studio'),
        (code: 'OUT-8833', label: 'Horizon Retail Group'),
        (code: 'OUT-8831', label: 'Veloce Architecture'),
      ],
    );
    if (scanned != null && mounted) {
      _searchController.text = scanned;
      context.read<OutwardBloc>().add(OutwardSearchChanged(scanned));
    }
  }

  Future<void> _confirmMarkReady(OutwardOrder order) async {
    final confirmed = await showWarehouseConfirmDialog(
      context,
      title: 'Mark ${order.id} ready?',
      subtitle: '${order.clientName}, ${order.units} units',
      confirmLabel: 'Mark Ready',
    );
    if (confirmed && mounted) {
      context.read<OutwardBloc>().add(
            OutwardOrderStatusUpdated(
              orderId: order.id,
              nextStatus: OutwardStatus.inTransit,
            ),
          );
    }
  }

  void _openOrderDetail(OutwardOrder order) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return BlocProvider.value(
          value: context.read<OutwardBloc>(),
          child: _OrderDetailSheet(orderId: order.id),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<OutwardBloc, OutwardState>(
          listenWhen: (prev, curr) => prev.bannerTick != curr.bannerTick,
          listener: (context, state) {
            if (state.bannerTitle != null) {
              showWarehouseSuccessBanner(
                context,
                title: state.bannerTitle!,
                subtitle: 'Dispatch sound & status synced',
              );
              widget.onDataMutated();
            }
          },
        ),
        BlocListener<OutwardBloc, OutwardState>(
          listenWhen: (prev, curr) => prev.errorTick != curr.errorTick,
          listener: (context, state) {
            if (state.errorMessage != null) {
              showWarehouseAlertBanner(
                context,
                title: 'Dispatch Alert',
                subtitle: state.errorMessage!,
              );
            }
          },
        ),
      ],
      child: BlocBuilder<OutwardBloc, OutwardState>(
        builder: (context, state) {
        final filtered = state.filteredOrders;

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
                      Text('Outward dispatch', style: AppTypography.screenTitle),
                      const SizedBox(height: 2),
                      Text(
                        '${state.orders.length} active orders, ${widget.hubName}',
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
              hintText: 'Search order ID or client',
              onChanged: (q) =>
                  context.read<OutwardBloc>().add(OutwardSearchChanged(q)),
              onClear: () =>
                  context.read<OutwardBloc>().add(const OutwardSearchChanged('')),
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedFilterBar<OutwardFilter>(
              selected: state.filter,
              onSelected: (f) =>
                  context.read<OutwardBloc>().add(OutwardFilterChanged(f)),
              items: [
                FilterSegmentItem(
                  value: OutwardFilter.all,
                  label: 'All ${state.orders.length}',
                ),
                FilterSegmentItem(
                  value: OutwardFilter.packing,
                  label: 'Packing ${state.packingCount}',
                ),
                FilterSegmentItem(
                  value: OutwardFilter.inTransit,
                  label: 'In Transit ${state.inTransitCount}',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.status == OutwardLoadStatus.loading && state.orders.isEmpty)
              const WarehouseListSkeleton(showActionButton: true)
            else if (state.status == OutwardLoadStatus.failure)
              WarehouseErrorCard(
                onRetry: () =>
                    context.read<OutwardBloc>().add(const OutwardOrdersLoaded()),
              )
            else if (filtered.isEmpty)
              WarehouseEmptyCard(
                title: 'No orders found',
                subtitle: 'Try another order ID or client.',
                actionLabel: 'Clear search',
                onAction: () {
                  _searchController.clear();
                  context.read<OutwardBloc>()
                    ..add(const OutwardSearchChanged(''))
                    ..add(const OutwardFilterChanged(OutwardFilter.all));
                },
              )
            else
              ...List.generate(filtered.length, (index) {
                final order = filtered[index];
                final isBusy = state.activeActionId == order.id;

                final (bg, fg, anim, pillLabel, tone) = switch (order.status) {
                  OutwardStatus.packing => (
                      AppColors.warningTint,
                      AppColors.warning,
                      UseAnimType.box,
                      'Packing',
                      StatusTone.warning,
                    ),
                  OutwardStatus.inTransit => (
                      AppColors.infoTint,
                      AppColors.info,
                      UseAnimType.truck,
                      'In Transit',
                      StatusTone.info,
                    ),
                  OutwardStatus.delivered => (
                      AppColors.successTint,
                      AppColors.success,
                      UseAnimType.checkCircle,
                      'Delivered',
                      StatusTone.success,
                    ),
                };

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: WarehouseCard(
                    onTap: () => _openOrderDetail(order),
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
                                color: bg,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              alignment: Alignment.center,
                              child: UseAnimationIcon(
                                type: anim,
                                size: 22,
                                color: fg,
                                triggerKey: order.status,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.clientName,
                                    style: AppTypography.cardTitle,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(order.id, style: AppTypography.meta),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: pillLabel,
                              tone: tone,
                              animType: anim,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                '${order.carrier}\n${order.destination}',
                                style: AppTypography.bodyMuted,
                              ),
                            ),
                            RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${order.units}',
                                    style: AppTypography.screenTitle,
                                  ),
                                  TextSpan(
                                    text: ' units',
                                    style: AppTypography.meta,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (order.status == OutwardStatus.packing) ...[
                          const SizedBox(height: 14),
                          PrimaryActionButton(
                            label: 'Mark Ready',
                            animIcon: UseAnimType.checkCircle,
                            isLoading: isBusy,
                            onPressed: () => _confirmMarkReady(order),
                          ),
                        ],
                      ],
                    ),
                  )
                      .animate(key: ValueKey('${order.id}-${order.status}'))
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

/// Interactive order view & animated status stepper sheet.
class _OrderDetailSheet extends StatelessWidget {
  const _OrderDetailSheet({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OutwardBloc, OutwardState>(
      builder: (context, state) {
        final order = state.orders.firstWhere(
          (o) => o.id == orderId,
          orElse: () => state.orders.first,
        );

        final stepIndex = switch (order.status) {
          OutwardStatus.packing => 0,
          OutwardStatus.inTransit => 1,
          OutwardStatus.delivered => 2,
        };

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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.clientName, style: AppTypography.screenTitle),
                        Text(
                          '${order.id} · ${order.carrier} · ${order.destination}',
                          style: AppTypography.meta,
                        ),
                      ],
                    ),
                  ),
                  Text('${order.units} units', style: AppTypography.sectionTitle),
                ],
              ),
              const SizedBox(height: 18),
              // Animated status progress track
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (stepIndex + 1) / 3),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        stepIndex == 2 ? AppColors.success : AppColors.primary,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StepLabel(title: 'Packing', active: stepIndex >= 0),
                  _StepLabel(title: 'In Transit', active: stepIndex >= 1),
                  _StepLabel(title: 'Delivered', active: stepIndex >= 2),
                ],
              ),
              const SizedBox(height: 20),
              if (order.status == OutwardStatus.packing)
                PrimaryActionButton(
                  label: 'Dispatch Order (In Transit)',
                  animIcon: UseAnimType.truck,
                  onPressed: () {
                    context.read<OutwardBloc>().add(
                          OutwardOrderStatusUpdated(
                            orderId: order.id,
                            nextStatus: OutwardStatus.inTransit,
                          ),
                        );
                    Navigator.of(context).pop();
                  },
                )
              else if (order.status == OutwardStatus.inTransit)
                PrimaryActionButton(
                  label: 'Confirm Delivered',
                  animIcon: UseAnimType.checkCircle,
                  onPressed: () {
                    context.read<OutwardBloc>().add(
                          OutwardOrderStatusUpdated(
                            orderId: order.id,
                            nextStatus: OutwardStatus.delivered,
                          ),
                        );
                    Navigator.of(context).pop();
                  },
                )
              else
                const Center(
                  child: StatusPill(
                    label: 'Shipment Completed',
                    tone: StatusTone.success,
                    animType: UseAnimType.checkCircle,
                  ),
                ),
              const SizedBox(height: 10),
              SecondaryActionButton(
                label: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}

class _StepLabel extends StatelessWidget {
  const _StepLabel({required this.title, required this.active});

  final String title;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        color: active ? AppColors.textPrimary : AppColors.textTertiary,
      ),
    );
  }
}

/// Modal form triggered by the `Dispatch` FAB on the Outward screen.
Future<void> showCreateDispatchSheet(BuildContext context) async {
  final clientController = TextEditingController();
  final destinationController = TextEditingController();
  final unitsController = TextEditingController(text: '120');
  String carrier = 'FedEx Freight';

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
                  Text('New Outward Dispatch', style: AppTypography.sectionTitle),
                  const SizedBox(height: 14),
                  TextField(
                    controller: clientController,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      hintText: 'Client (e.g. Meridian Studio)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: destinationController,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      hintText: 'Destination (e.g. San Jose, CA)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: unitsController,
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
                        child: DropdownButtonFormField<String>(
                          initialValue: carrier,
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: AppColors.background,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'FedEx Freight',
                              child: Text('FedEx Freight'),
                            ),
                            DropdownMenuItem(
                              value: 'UPS Ground',
                              child: Text('UPS Ground'),
                            ),
                            DropdownMenuItem(
                              value: 'Local Courier',
                              child: Text('Local Courier'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => carrier = v);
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
                          label: 'Dispatch',
                          animIcon: UseAnimType.truck,
                          onPressed: () {
                            final units = int.tryParse(unitsController.text) ?? 0;
                            context.read<OutwardBloc>().add(
                                  OutwardOrderCreated(
                                    clientName: clientController.text,
                                    carrier: carrier,
                                    destination: destinationController.text,
                                    units: units,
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
