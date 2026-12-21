import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';

/// Page 5 loading card with animated Lottie spinner.
class WarehouseLoadingCard extends StatelessWidget {
  const WarehouseLoadingCard({
    super.key,
    this.title = 'Loading orders',
    this.subtitle = 'Please wait',
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const UseAnimationIcon(
              type: UseAnimType.loading2,
              size: 26,
              color: AppColors.textSecondary,
              repeat: true,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.cardTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.meta),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page 5 empty state card with animated `searchToX` icon and Clear button.
class WarehouseEmptyCard extends StatelessWidget {
  const WarehouseEmptyCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const UseAnimationIcon(
                  type: UseAnimType.searchToX,
                  size: 24,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.cardTitle),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.meta),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SecondaryActionButton(
            label: actionLabel,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

/// Page 5 error card with animated `wifiOff` icon and Retry CTA.
class WarehouseErrorCard extends StatelessWidget {
  const WarehouseErrorCard({
    super.key,
    this.title = 'Could not load orders',
    this.subtitle = 'Check your connection.',
    required this.onRetry,
  });

  final String title;
  final String subtitle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.criticalTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const UseAnimationIcon(
                  type: UseAnimType.wifiOff,
                  size: 24,
                  color: AppColors.critical,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.cardTitle),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.meta),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SecondaryActionButton(
            label: 'Retry',
            animIcon: UseAnimType.refreshCcw,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

enum WarehouseBannerTone { success, warning, critical, info }

OverlayEntry? _activeTopBannerEntry;

/// Displays an animated floating notification or alert banner anchored at the top.
void showWarehouseTopNotification(
  BuildContext context, {
  required String title,
  String subtitle = 'Status updated',
  WarehouseBannerTone tone = WarehouseBannerTone.success,
  Duration duration = const Duration(milliseconds: 2600),
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeTopBannerEntry?.remove();
  _activeTopBannerEntry = null;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) {
      return _TopNotificationOverlay(
        title: title,
        subtitle: subtitle,
        tone: tone,
        duration: duration,
        onRemoved: () {
          if (_activeTopBannerEntry == entry) {
            _activeTopBannerEntry?.remove();
            _activeTopBannerEntry = null;
          }
        },
      );
    },
  );

  _activeTopBannerEntry = entry;
  overlay.insert(entry);
}

/// Animated top floating success notification banner (`OUT-8834 marked ready`).
void showWarehouseSuccessBanner(
  BuildContext context, {
  required String title,
  String subtitle = 'Success message',
}) {
  showWarehouseTopNotification(
    context,
    title: title,
    subtitle: subtitle,
    tone: WarehouseBannerTone.success,
  );
}

/// Animated top floating alert banner for warnings and validation/action errors.
void showWarehouseAlertBanner(
  BuildContext context, {
  required String title,
  required String subtitle,
  WarehouseBannerTone tone = WarehouseBannerTone.critical,
}) {
  showWarehouseTopNotification(
    context,
    title: title,
    subtitle: subtitle,
    tone: tone,
    duration: const Duration(milliseconds: 3200),
  );
}

class _TopNotificationOverlay extends StatefulWidget {
  const _TopNotificationOverlay({
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.duration,
    required this.onRemoved,
  });

  final String title;
  final String subtitle;
  final WarehouseBannerTone tone;
  final Duration duration;
  final VoidCallback onRemoved;

  @override
  State<_TopNotificationOverlay> createState() =>
      _TopNotificationOverlayState();
}

class _TopNotificationOverlayState extends State<_TopNotificationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _autoDismissTimer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _controller.forward();
    _autoDismissTimer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _autoDismissTimer?.cancel();
    await _controller.reverse();
    if (mounted) {
      widget.onRemoved();
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (accent, tint, animType) = switch (widget.tone) {
      WarehouseBannerTone.success => (
          AppColors.success,
          AppColors.successTint,
          UseAnimType.checkCircle,
        ),
      WarehouseBannerTone.warning => (
          AppColors.warning,
          AppColors.warningTint,
          UseAnimType.alertTriangle,
        ),
      WarehouseBannerTone.critical => (
          AppColors.critical,
          AppColors.criticalTint,
          UseAnimType.alertCircle,
        ),
      WarehouseBannerTone.info => (
          AppColors.info,
          AppColors.infoTint,
          UseAnimType.notification,
        ),
    };

    final topInset = MediaQuery.paddingOf(context).top;

    return Positioned(
      top: topInset + 10,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Dismissible(
            key: ValueKey('top-banner-${widget.title}-${widget.subtitle}'),
            direction: DismissDirection.up,
            onDismissed: (_) {
              _autoDismissTimer?.cancel();
              widget.onRemoved();
            },
            child: Material(
              type: MaterialType.transparency,
              child: GestureDetector(
                onTap: _dismiss,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent.withValues(alpha: 0.32)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: UseAnimationIcon(
                          type: animType,
                          size: 24,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(widget.title, style: AppTypography.cardTitle),
                            const SizedBox(height: 2),
                            Text(widget.subtitle, style: AppTypography.meta),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textTertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Page 5 confirmation modal (`Mark OUT-8834 ready?` / `Cancel` / `Mark Ready`).
Future<bool> showWarehouseConfirmDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  String confirmLabel = 'Mark Ready',
  String cancelLabel = 'Cancel',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const UseAnimationIcon(
                      type: UseAnimType.help,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppTypography.sectionTitle),
                        const SizedBox(height: 2),
                        Text(subtitle, style: AppTypography.meta),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SecondaryActionButton(
                      label: cancelLabel,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryActionButton(
                      label: confirmLabel,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}
