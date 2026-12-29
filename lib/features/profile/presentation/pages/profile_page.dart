import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/security/pin_lock_service.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/pin_lock_page.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';

/// Premium full-screen Profile page matching the airy editorial halo-avatar
/// card reference, adapted to our warm burnt-tangerine & floating white palette.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.session,
    required this.soundService,
    required this.onOpenCustomers,
    required this.onOpenUsers,
    this.summary,
    this.onOpenPi,
    this.onOpenInventory,
    this.onOpenEmployees,
    this.onOpenReports,
    this.onOpenHistory,
  });

  final UserSession session;
  final SoundEffectService soundService;
  final DashboardSummary? summary;
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenUsers;
  final VoidCallback? onOpenPi;
  final VoidCallback? onOpenInventory;
  final VoidCallback? onOpenEmployees;
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenHistory;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  bool _signingOut = false;
  bool _pinEnabled = false;
  bool _biometricEnabled = false;
  bool _bioAvailable = false;
  bool _togglingBio = false;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _pinEnabled = widget.session.pinEnabled;
    _biometricEnabled = widget.session.biometricEnabled;
    _loadPinStatus();
  }

  Future<void> _loadPinStatus() async {
    if (!sl.isRegistered<PinLockService>()) return;
    final pinService = sl<PinLockService>();
    final bioAvail = await pinService.isBiometricAvailable();
    try {
      final status = await pinService.getSecurityStatus();
      if (!mounted) return;
      setState(() {
        _pinEnabled = status.pinEnabled;
        _biometricEnabled = status.biometricEnabled;
        _bioAvailable = bioAvail;
      });
    } catch (_) {
      if (mounted) setState(() => _bioAvailable = bioAvail);
    }
  }

  Future<void> _toggleBiometric() async {
    if (_togglingBio || !sl.isRegistered<PinLockService>()) return;
    setState(() => _togglingBio = true);
    try {
      final next =
          await sl<PinLockService>().setBiometricEnabled(!_biometricEnabled);
      if (!mounted) return;
      setState(() {
        _biometricEnabled = next;
        _togglingBio = false;
      });
      showWarehouseSuccessBanner(
        context,
        title: next ? 'Face ID / Fingerprint On' : 'Biometric Lock Off',
        subtitle: next
            ? 'You can unlock quickly using biometrics'
            : 'Use your 4-digit PIN to unlock',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _togglingBio = false);
      showWarehouseAlertBanner(
        context,
        title: 'Update failed',
        subtitle: 'Could not update biometric preference.',
      );
    }
  }

  Future<void> _openPinFlow(PinLockMode mode) async {
    if (!sl.isRegistered<PinLockService>()) return;
    final pinService = sl<PinLockService>();
    final saved = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (routeContext, _, _) => PinLockPage(
          mode: mode,
          pinService: pinService,
          biometricEnabled: _biometricEnabled,
          onCancel: () => Navigator.of(routeContext).pop(false),
          onSuccess: () => Navigator.of(routeContext).pop(true),
          onSessionExpired: () {
            Navigator.of(routeContext).popUntil((r) => r.isFirst);
            context.read<AuthBloc>().add(const AuthLogoutRequested());
          },
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadPinStatus();
      if (!mounted) return;
      final title = switch (mode) {
        PinLockMode.change => 'PIN updated',
        PinLockMode.disable => 'PIN lock removed',
        _ => 'App PIN enabled',
      };
      showWarehouseSuccessBanner(
        context,
        title: title,
        subtitle: mode == PinLockMode.disable
            ? 'You can set a new PIN anytime'
            : 'Synced securely with server',
      );
    }
  }

  Future<void> _disablePin() async {
    await _openPinFlow(PinLockMode.disable);
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmSignOut() async {
    if (_signingOut) return;
    final confirmed = await showWarehouseConfirmDialog(
      context,
      title: 'Sign out?',
      subtitle:
          'You will be signed out of New Maruti Techno and returned to the login screen.',
      confirmLabel: 'Sign Out',
      cancelLabel: 'Cancel',
      icon: LucideGlyph.lock,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _signingOut = true);
    final allowMotion = AppMotion.enabled(context);
    if (allowMotion) {
      await _entryCtrl.reverse();
    }
    if (!mounted) return;
    // Pop back to root so the AuthBloc transition to LoginPage animates smoothly.
    Navigator.of(context).popUntil((route) => route.isFirst);
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final summary = widget.summary;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final muted = widget.soundService.isMuted;

    final menuItems = <_ProfileMenuItemSpec>[
      if (session.hasAccess(PageAccessKey.pi) && widget.onOpenPi != null)
        _ProfileMenuItemSpec(
          icon: LucideGlyph.receipt,
          title: 'Purchase (PI)',
          subtitle: 'Supplier challans, GST & PDFs',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenPi!();
          },
        ),
      if ((session.hasAccess(PageAccessKey.inventory) ||
              session.hasAccess(PageAccessKey.outward)) &&
          widget.onOpenInventory != null)
        _ProfileMenuItemSpec(
          icon: LucideGlyph.warehouse,
          title: session.hasAccess(PageAccessKey.inventory)
              ? 'Inventory & Stock History'
              : 'Stock Deduct (-)',
          subtitle: session.hasAccess(PageAccessKey.inventory)
              ? 'Supplier stock levels & adjustments'
              : 'Deduct plating stock & view batches',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenInventory!();
          },
        ),
      if (session.hasAccess(PageAccessKey.employees) &&
          widget.onOpenEmployees != null)
        _ProfileMenuItemSpec(
          icon: LucideGlyph.users,
          title: 'Employees & Payroll',
          subtitle: 'Attendance, Upad & salary slips',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenEmployees!();
          },
        ),
      if (session.hasAccess(PageAccessKey.report) &&
          widget.onOpenReports != null)
        _ProfileMenuItemSpec(
          icon: LucideGlyph.barChart2,
          title: 'Reports & Statements',
          subtitle: 'Monthly, party, item & PI PDFs',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenReports!();
          },
        ),
      if (session.hasAccess(PageAccessKey.customer))
        _ProfileMenuItemSpec(
          icon: LucideGlyph.user,
          title: 'Parties & Item Assignments',
          subtitle: 'Customer & supplier directory',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenCustomers();
          },
        ),
      if (session.isAdmin && widget.onOpenHistory != null)
        _ProfileMenuItemSpec(
          icon: LucideGlyph.history,
          title: 'User Activity History',
          subtitle: 'Audit logs across modules',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenHistory!();
          },
        ),
      if (session.isAdmin)
        _ProfileMenuItemSpec(
          icon: LucideGlyph.shieldCheck,
          title: 'Users & Access Control',
          subtitle: 'Manage roles & permissions',
          onTap: () {
            Navigator.of(context).pop();
            widget.onOpenUsers();
          },
        ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: AnimatedBuilder(
          animation: _entryCtrl,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_entryCtrl.value);
            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 18 * (1.0 - t)),
                child: child,
              ),
            );
          },
          child: Stack(
            children: [
              // Soft warm-orange editorial halo behind the circular avatar.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 320,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.55, 1.0],
                      colors: [
                        const Color(0xFFFFE2CC),
                        const Color(0xFFFFF2E8).withValues(alpha: 0.9),
                        AppColors.background,
                      ],
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 8),
                    child: Row(
                      children: [
                        PremiumCircleIconButton(
                          icon: LucideGlyph.chevronLeft,
                          size: 42,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Profile',
                            style: AppTypography.authHeroTitle.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.45,
                              color: const Color(0xFF1A130E),
                            ),
                          ),
                        ),
                        PremiumCircleIconButton(
                          icon: muted ? LucideGlyph.bell : LucideGlyph.bell,
                          iconColor: muted
                              ? AppColors.textTertiary
                              : AppColors.accentOrange,
                          size: 42,
                          tooltip:
                              muted ? 'Enable sound' : 'Mute sound',
                          onPressed: () {
                            setState(() {
                              widget.soundService.setMuted(!muted);
                            });
                            if (muted) {
                              widget.soundService
                                  .play(WarehouseSound.statusUpdated);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        bottomInset + 28,
                      ),
                      child: Column(
                        children: [
                          // Centered halo avatar matching reference right screen.
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 124,
                                height: 124,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              Container(
                                width: 106,
                                height: 106,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ),
                              Container(
                                width: 92,
                                height: 92,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFF9248),
                                      Color(0xFFEA580C),
                                      Color(0xFFC2410C),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accentOrange
                                          .withValues(alpha: 0.28),
                                      blurRadius: 22,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  session.initials,
                                  style: AppTypography.stockValueHero.copyWith(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Floating Identity + Live API KPI card.
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0E111827),
                                  blurRadius: 26,
                                  offset: Offset(0, 8),
                                ),
                                BoxShadow(
                                  color: Color(0x05111827),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            session.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.sectionTitle
                                                .copyWith(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.3,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '@${session.username}',
                                            style: AppTypography.meta.copyWith(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: session.isAdmin
                                            ? AppColors.textPrimary
                                            : AppColors.primaryTint,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        session.role.toUpperCase(),
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.4,
                                          color: session.isAdmin
                                              ? Colors.white
                                              : AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (summary != null) ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _ProfileStatTile(
                                          value:
                                              '${summary.kpis.totalInwards}',
                                          label: 'Inwards',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ProfileStatTile(
                                          value:
                                              '${summary.kpis.totalOutwards}',
                                          label: 'Outwards',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _ProfileStatTile(
                                          value: '${summary.kpis.totalItems}',
                                          label: 'Items',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 14),
                                // Sleek status / sound banner inspired by reference dark pill strip.
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    11,
                                    10,
                                    11,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFFFF5EC),
                                        Color(0xFFFFE6D1),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Row(
                                    children: [
                                      const AppLucideIcon(
                                        LucideGlyph.zap,
                                        size: 18,
                                        color: AppColors.accentOrange,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Sound Feedback',
                                              style: AppTypography.cardTitle
                                                  .copyWith(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF1A130E),
                                              ),
                                            ),
                                            Text(
                                              muted
                                                  ? 'Muted — haptics only'
                                                  : 'Audio cues enabled',
                                              style: AppTypography.meta
                                                  .copyWith(
                                                fontSize: 10.5,
                                                color: const Color(0xFF7A5F4D),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          setState(() {
                                            widget.soundService
                                                .setMuted(!muted);
                                          });
                                          if (muted) {
                                            widget.soundService.play(
                                              WarehouseSound.statusUpdated,
                                            );
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF7C3A12)
                                                    .withValues(alpha: 0.08),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            muted ? 'Turn On' : 'Mute',
                                            style: AppTypography.badge.copyWith(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.accentOrange,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                // App PIN Lock setup / change / remove row
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    11,
                                    10,
                                    11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F7F9),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Row(
                                    children: [
                                      AppLucideIcon(
                                        LucideGlyph.shieldCheck,
                                        size: 18,
                                        color: _pinEnabled
                                            ? AppColors.success
                                            : const Color(0xFF2563EB),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'App PIN Lock',
                                              style: AppTypography.cardTitle
                                                  .copyWith(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF1A130E),
                                              ),
                                            ),
                                            Text(
                                              _pinEnabled
                                                  ? '4-digit passcode enabled'
                                                  : 'Optional quick unlock PIN',
                                              style: AppTypography.meta
                                                  .copyWith(
                                                fontSize: 10.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_pinEnabled) ...[
                                        GestureDetector(
                                          onTap: _disablePin,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 6,
                                            ),
                                            child: Text(
                                              'Remove',
                                              style: AppTypography.badge.copyWith(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.critical,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => _openPinFlow(
                                          _pinEnabled
                                              ? PinLockMode.change
                                              : PinLockMode.setup,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x0F111827),
                                                blurRadius: 8,
                                                offset: Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            _pinEnabled ? 'Change' : 'Set PIN',
                                            style: AppTypography.badge.copyWith(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: _pinEnabled
                                                  ? AppColors.accentOrange
                                                  : const Color(0xFF2563EB),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_pinEnabled && _bioAvailable) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      11,
                                      10,
                                      11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6F7F9),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Row(
                                      children: [
                                        AppLucideIcon(
                                          LucideGlyph.lock,
                                          size: 18,
                                          color: _biometricEnabled
                                              ? AppColors.success
                                              : AppColors.textSecondary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Face ID / Fingerprint',
                                                style: AppTypography.cardTitle
                                                    .copyWith(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: const Color(0xFF1A130E),
                                                ),
                                              ),
                                              Text(
                                                _biometricEnabled
                                                    ? 'Auto-prompt enabled'
                                                    : 'Tap to enable quick unlock',
                                                style: AppTypography.meta
                                                    .copyWith(
                                                  fontSize: 10.5,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _togglingBio
                                              ? null
                                              : _toggleBiometric,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x0F111827),
                                                  blurRadius: 8,
                                                  offset: Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              _biometricEnabled
                                                  ? 'Turn Off'
                                                  : 'Enable',
                                              style: AppTypography.badge
                                                  .copyWith(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _biometricEnabled
                                                    ? AppColors.textSecondary
                                                    : AppColors.success,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (menuItems.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            // Grouped white menu card matching reference right screen list.
                            Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0D111827),
                                    blurRadius: 24,
                                    offset: Offset(0, 8),
                                  ),
                                  BoxShadow(
                                    color: Color(0x04111827),
                                    blurRadius: 5,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0; i < menuItems.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        thickness: 1,
                                        indent: 56,
                                        endIndent: 16,
                                        color: Color(0xFFF1F3F6),
                                      ),
                                    _ProfileMenuRow(spec: menuItems[i]),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SecondaryActionButton(
                            height: 52,
                            label: 'Sign Out',
                            accentColor: AppColors.critical,
                            tintColor: AppColors.criticalTint,
                            onPressed: _confirmSignOut,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  const _ProfileStatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTypography.statValue.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.meta.copyWith(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuItemSpec {
  const _ProfileMenuItemSpec({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final LucideGlyph icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({required this.spec});

  final _ProfileMenuItemSpec spec;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: spec.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Color(0xFFF6F7F9),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppLucideIcon(
                spec.icon,
                size: 17,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spec.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    spec.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.meta.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const AppLucideIcon(
              LucideGlyph.chevronRight,
              size: 18,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
