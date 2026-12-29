import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/orbital_brand_logo.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';

/// System inline loading card (40px #ECEEF2 circle tile, 12.5/600 title, 11/400 subtitle).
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
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const UseAnimationIcon(
              type: UseAnimType.loading2,
              size: 20,
              color: AppColors.textSecondary,
              repeat: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.cardTitle.copyWith(fontSize: 12.5)),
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

/// System empty state card with 40px circular icon tile and optional action button.
class WarehouseEmptyCard extends StatelessWidget {
  const WarehouseEmptyCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return WarehouseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const UseAnimationIcon(
                  type: UseAnimType.searchToX,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.cardTitle.copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.meta),
                  ],
                ),
              ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            SecondaryActionButton(
              label: actionLabel!,
              onPressed: onAction!,
            ),
          ],
        ],
      ),
    );
  }
}

/// System error card with 40px #FDE8E8 circle tile, #B42318 wifiOff icon, and Retry CTA.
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
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.criticalTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const AppLucideIcon(
                  LucideGlyph.wifiOff,
                  size: 20,
                  color: AppColors.critical,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.cardTitle.copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.meta),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SecondaryActionButton(
            label: 'Retry',
            icon: LucideGlyph.refreshCw,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

/// Full-screen slow-loading view matching `09_loading.html` (orbital 210px logo + 1.6s slide bar).
class WarehouseSlowLoadingView extends StatefulWidget {
  const WarehouseSlowLoadingView({
    super.key,
    this.title = 'Fetching your latest data',
    this.subtitle =
        'This is taking longer than usual. Please keep the app open.',
  });

  final String title;
  final String subtitle;

  @override
  State<WarehouseSlowLoadingView> createState() =>
      _WarehouseSlowLoadingViewState();
}

class _WarehouseSlowLoadingViewState extends State<WarehouseSlowLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideCtrl;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.enabled(context)) {
      _slideCtrl.repeat();
    } else {
      _slideCtrl.stop();
      _slideCtrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DarkGridBackdrop(
      child: SafeArea(
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const OrbitalBrandLogo(size: 210, discSize: 138, logoWidth: 100),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  children: [
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: AppTypography.screenTitle.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.appBarSubtitle,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Container(
                width: 140,
                height: 4,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: AnimatedBuilder(
                  animation: _slideCtrl,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_slideCtrl.value);
                    const barWidth = 56.0;
                    final dx = -barWidth + (140 + barWidth) * t;
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Transform.translate(
                        offset: Offset(dx, 0),
                        child: Container(
                          width: barWidth,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.accentOrange,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen network offline view matching `10_network.html`.
class WarehouseNetworkErrorView extends StatelessWidget {
  const WarehouseNetworkErrorView({
    super.key,
    required this.onRetry,
    this.title = 'No internet connection',
    this.subtitle = 'Check your Wi-Fi or mobile data, then try again.',
  });

  final VoidCallback onRetry;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _FullScreenStatusState(
      haloColor: AppColors.accentOrange.withValues(alpha: 0.12),
      badgeBg: AppColors.primaryTint,
      badgeFg: AppColors.primary,
      icon: LucideGlyph.wifiOff,
      title: title,
      subtitle: subtitle,
      onRetry: onRetry,
    );
  }
}

/// Full-screen generic error view matching `11_error.html`.
class WarehouseSystemErrorView extends StatelessWidget {
  const WarehouseSystemErrorView({
    super.key,
    required this.onRetry,
    this.title = 'Something went wrong',
    this.subtitle = 'We could not load your data. Please try again in a moment.',
    this.errorCode = '500',
  });

  final VoidCallback onRetry;
  final String title;
  final String subtitle;
  final String? errorCode;

  @override
  Widget build(BuildContext context) {
    return _FullScreenStatusState(
      haloColor: AppColors.stockCritical.withValues(alpha: 0.10),
      badgeBg: AppColors.criticalTint,
      badgeFg: AppColors.critical,
      icon: LucideGlyph.alertTriangle,
      title: title,
      subtitle: subtitle,
      onRetry: onRetry,
      footerText: errorCode != null ? 'Error code: $errorCode' : null,
    );
  }
}

class _FullScreenStatusState extends StatefulWidget {
  const _FullScreenStatusState({
    required this.haloColor,
    required this.badgeBg,
    required this.badgeFg,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onRetry,
    this.footerText,
  });

  final Color haloColor;
  final Color badgeBg;
  final Color badgeFg;
  final LucideGlyph icon;
  final String title;
  final String subtitle;
  final VoidCallback onRetry;
  final String? footerText;

  @override
  State<_FullScreenStatusState> createState() => _FullScreenStatusStateState();
}

class _FullScreenStatusStateState extends State<_FullScreenStatusState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.enabled(context)) {
      _pulseCtrl.repeat(reverse: true);
    } else {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(_pulseCtrl.value);
                    final scale = 0.92 + (1.05 - 0.92) * t;
                    final opacity = 0.45 + (1.0 - 0.45) * t;
                    return Transform.scale(
                      scale: scale,
                      child: Opacity(opacity: opacity, child: child),
                    );
                  },
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      color: widget.haloColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.10),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: widget.badgeBg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AppLucideIcon(widget.icon, size: 30, color: widget.badgeFg),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: AppTypography.stockOnHand,
          ),
          const SizedBox(height: 8),
          Text(
            widget.subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: 20),
          PrimaryActionButton(
            label: 'Try again',
            icon: LucideGlyph.refreshCw,
            expanded: false,
            height: 52,
            borderRadius: 26,
            shadowColor: AppColors.accentOrange.withValues(alpha: 0.30),
            textStyle: AppTypography.button.copyWith(fontSize: 14),
            onPressed: widget.onRetry,
          ),
          if (widget.footerText != null) ...[
            const SizedBox(height: 20),
            Text(
              widget.footerText!,
              style: AppTypography.meta.copyWith(fontSize: 10.5),
            ),
          ],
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
  String subtitle = 'Success',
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
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.12),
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
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: UseAnimationIcon(
                          type: animType,
                          size: 20,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              style:
                                  AppTypography.cardTitle.copyWith(fontSize: 12.5),
                            ),
                            const SizedBox(height: 2),
                            Text(widget.subtitle, style: AppTypography.meta),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const AppLucideIcon(
                        LucideGlyph.x,
                        size: 16,
                        color: AppColors.textSecondary,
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

/// Modern animated confirmation dialog with blurred scrim, glowing circular
/// icon badge, rounded 28px white card, and sculptural pill buttons.
Future<bool> showWarehouseConfirmDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  String confirmLabel = 'Mark Ready',
  String cancelLabel = 'Cancel',
  LucideGlyph icon = LucideGlyph.helpCircle,
  bool isDestructive = false,
}) async {
  final allowMotion = AppMotion.enabled(context);

  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration:
        allowMotion ? const Duration(milliseconds: 240) : Duration.zero,
    transitionBuilder: (dialogCtx, animation, _, child) {
      if (!allowMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 6 * animation.value,
          sigmaY: 6 * animation.value,
        ),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) {
      final accent = isDestructive ? AppColors.critical : AppColors.accentOrange;
      final tint =
          isDestructive ? AppColors.criticalTint : AppColors.primaryTint;

      return Center(
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 340),
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x24111827),
                  blurRadius: 42,
                  offset: Offset(0, 16),
                ),
                BoxShadow(
                  color: Color(0x0A111827),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: tint,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.22),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: AppLucideIcon(
                    icon,
                    size: 26,
                    strokeWidth: 1.85,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMuted.copyWith(
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryActionButton(
                        height: 46,
                        label: cancelLabel,
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: isDestructive
                          ? GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFEF4444),
                                      Color(0xFFDC2626),
                                      Color(0xFFB91C1C),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFDC2626)
                                          .withValues(alpha: 0.30),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  confirmLabel,
                                  style: AppTypography.button.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          : PrimaryActionButton(
                              height: 46,
                              label: confirmLabel,
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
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
  return result ?? false;
}
