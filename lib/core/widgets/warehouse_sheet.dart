import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';

/// Shared bottom-sheet header with title, optional subtitle, and >=48x48 close (X) button.
class WarehouseSheetHeader extends StatelessWidget {
  const WarehouseSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppTypography.sectionTitle.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: AppColors.homeInk,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: AppTypography.meta.copyWith(
                    fontSize: 12,
                    color: AppColors.homeMuted,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 6),
          trailing!,
        ],
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            key: const ValueKey('sheet-close-btn'),
            tooltip: 'Close',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: onClose ?? () => Navigator.of(context).maybePop(),
            icon: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const AppLucideIcon(
                LucideGlyph.x,
                size: 18,
                strokeWidth: 1.85,
                color: AppColors.homeInk,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Prompts before discarding unsaved form input inside a bottom sheet.
Future<bool> confirmDiscardSheetChanges(BuildContext context) {
  return showWarehouseConfirmDialog(
    context,
    title: 'Discard unsaved changes?',
    subtitle:
        'You have entered details in this form. Closing now will discard them.',
    confirmLabel: 'Discard',
    cancelLabel: 'Keep editing',
  );
}

/// Opens a consistent rounded modal bottom sheet that routes swipe-down,
/// outside-tap, back button, and close button uniformly through [PopScope]
/// so unsaved forms prompt before discarding.
Future<T?> showWarehouseBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool Function()? hasUnsavedChanges,
  EdgeInsetsGeometry margin = const EdgeInsets.fromLTRB(12, 12, 12, 14),
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(22, 14, 22, 26),
  Color surfaceColor = AppColors.surface,
  bool useRootNavigator = false,
}) {
  final allowMotion = AppMotion.enabled(context);

  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    barrierDismissible: false,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration:
        allowMotion ? const Duration(milliseconds: 300) : Duration.zero,
    transitionBuilder: (context, animation, _, child) {
      if (!allowMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.28),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
    pageBuilder: (sheetContext, _, _) {
      return _WarehouseBottomSheetContainer(
        hasUnsavedChanges: hasUnsavedChanges,
        margin: margin,
        padding: padding,
        surfaceColor: surfaceColor,
        child: Builder(builder: builder),
      );
    },
  );
}

class _WarehouseBottomSheetContainer extends StatefulWidget {
  const _WarehouseBottomSheetContainer({
    required this.hasUnsavedChanges,
    required this.margin,
    required this.padding,
    required this.surfaceColor,
    required this.child,
  });

  final bool Function()? hasUnsavedChanges;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final Color surfaceColor;
  final Widget child;

  @override
  State<_WarehouseBottomSheetContainer> createState() =>
      _WarehouseBottomSheetContainerState();
}

class _WarehouseBottomSheetContainerState
    extends State<_WarehouseBottomSheetContainer> {
  double _dragOffset = 0;
  bool _confirming = false;

  bool get _isDirty => widget.hasUnsavedChanges?.call() ?? false;

  Future<void> _confirmAndClose() async {
    if (_confirming || !mounted) return;
    _confirming = true;
    final navigator = Navigator.of(context);
    final discard = await confirmDiscardSheetChanges(context);
    _confirming = false;
    if (discard && mounted) {
      navigator.pop();
    }
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    final next = _dragOffset + details.delta.dy;
    setState(() {
      _dragOffset = next < 0 ? 0 : next;
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final shouldDismiss = _dragOffset > 70 || velocity > 480;
    setState(() => _dragOffset = 0);
    if (shouldDismiss) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _handlePopAttempt(Object? result) async {
    if (!_isDirty) {
      if (mounted) Navigator.of(context).pop(result);
      return;
    }
    await _confirmAndClose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboardInset = mq.viewInsets.bottom;
    final systemBottom = mq.viewPadding.bottom;
    final maxSheetHeight = mq.size.height * 0.88 - keyboardInset;
    final hasGuard = widget.hasUnsavedChanges != null;

    return PopScope(
      canPop: !hasGuard,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handlePopAttempt(result);
      },
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox.expand(),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: keyboardInset > 0 ? keyboardInset + 8 : systemBottom,
                ),
                child: Transform.translate(
                    offset: Offset(0, _dragOffset),
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onVerticalDragUpdate: _onVerticalDragUpdate,
                      onVerticalDragEnd: _onVerticalDragEnd,
                      child: NotificationListener<OverscrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.axis == Axis.vertical &&
                              notification.overscroll < -24) {
                            Navigator.of(context).maybePop();
                            return true;
                          }
                          return false;
                        },
                        child: Container(
                          width: double.infinity,
                          constraints: BoxConstraints(
                            maxHeight: maxSheetHeight.clamp(
                              220.0,
                              mq.size.height,
                            ),
                            maxWidth: 560,
                          ),
                          margin: widget.margin,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1E111827),
                                blurRadius: 42,
                                offset: Offset(0, 14),
                              ),
                              BoxShadow(
                                color: Color(0x0A111827),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Material(
                            color: widget.surfaceColor,
                            borderRadius: BorderRadius.circular(32),
                            clipBehavior: Clip.antiAlias,
                            child: Padding(
                              padding: widget.padding,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 4,
                                    margin: const EdgeInsets.only(bottom: 14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE1E4EA),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  Flexible(child: widget.child),
                                  const SizedBox(height: 6),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
