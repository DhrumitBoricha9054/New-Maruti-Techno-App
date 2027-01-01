import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/security/pin_lock_service.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';

enum PinLockMode { unlock, setup, change, disable }

/// Clean, minimal, animated Quick PIN & Face ID / Fingerprint screen matching
/// the attached reference design pixel-for-pixel, backed by `/api/auth/mobile/*`.
class PinLockPage extends StatefulWidget {
  const PinLockPage({
    super.key,
    required this.mode,
    required this.pinService,
    required this.onSuccess,
    this.biometricEnabled = false,
    this.onSkip,
    this.onForgotPin,
    this.onSessionExpired,
    this.onCancel,
    this.showSkip = false,
    this.pinLockedInitially = false,
    this.lockedMessage,
  });

  final PinLockMode mode;
  final PinLockService pinService;
  final VoidCallback onSuccess;
  final bool biometricEnabled;
  final VoidCallback? onSkip;
  final VoidCallback? onForgotPin;
  final VoidCallback? onSessionExpired;
  final VoidCallback? onCancel;
  final bool showSkip;
  final bool pinLockedInitially;
  final String? lockedMessage;

  @override
  State<PinLockPage> createState() => _PinLockPageState();
}

enum _PinStep { verifyOld, enterNew, confirmNew, unlock, disableConfirm }

class _PinLockPageState extends State<PinLockPage>
    with SingleTickerProviderStateMixin {
  static const int _pinLength = 4;
  static const int _maxAttempts = 5;

  late _PinStep _step;
  late final AnimationController _shakeCtrl;

  String _digits = '';
  String _firstNewPin = '';
  String? _errorText;
  bool _busy = false;
  bool _isLocked = false;
  int _wrongAttempts = 0;
  bool _bioAvailable = false;
  bool _enableBiometric = false;
  bool _autoPromptedBio = false;

  @override
  void initState() {
    super.initState();
    _step = switch (widget.mode) {
      PinLockMode.unlock => _PinStep.unlock,
      PinLockMode.setup => _PinStep.enterNew,
      PinLockMode.change => _PinStep.verifyOld,
      PinLockMode.disable => _PinStep.disableConfirm,
    };
    _isLocked = widget.pinLockedInitially;
    if (_isLocked) {
      _errorText = widget.lockedMessage ??
          'PIN locked for 15 minutes due to 5 wrong attempts. Please sign in with password.';
    }
    _enableBiometric = widget.biometricEnabled;
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    final available = await widget.pinService.isBiometricAvailable();
    if (!mounted) return;
    setState(() {
      _bioAvailable = available;
      if (widget.mode == PinLockMode.setup && available) {
        _enableBiometric = true;
      }
    });

    if (widget.mode == PinLockMode.unlock &&
        widget.biometricEnabled &&
        available &&
        !_isLocked &&
        !_autoPromptedBio) {
      _autoPromptedBio = true;
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!mounted) return;
      await _triggerBiometricUnlock();
    }
  }

  Future<void> _triggerBiometricUnlock() async {
    if (_busy || _isLocked) return;
    setState(() => _busy = true);
    final outcome = await widget.pinService.unlockWithBiometrics();
    if (!mounted) return;
    switch (outcome) {
      case BiometricUnlockStatus.success:
        HapticFeedback.mediumImpact();
        widget.onSuccess();
      case BiometricUnlockStatus.sessionExpired:
        setState(() => _busy = false);
        widget.onSessionExpired?.call();
      case BiometricUnlockStatus.failedOrCancelled:
      case BiometricUnlockStatus.unavailable:
        setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  String get _title {
    if (_isLocked) return 'PIN Locked';
    return switch (_step) {
      _PinStep.unlock => 'Enter Passcode',
      _PinStep.verifyOld => 'Current PIN',
      _PinStep.enterNew =>
        widget.mode == PinLockMode.change ? 'New PIN' : 'Set App PIN',
      _PinStep.confirmNew => 'Confirm PIN',
      _PinStep.disableConfirm => 'Remove PIN',
    };
  }

  String get _subtitle {
    if (_isLocked) {
      return 'Too many failed attempts. Sign in with password.';
    }
    return switch (_step) {
      _PinStep.unlock => 'Enter your 4-digit PIN to unlock',
      _PinStep.verifyOld => 'Verify your existing 4-digit PIN',
      _PinStep.enterNew => 'Choose a 4-digit PIN for quick access',
      _PinStep.confirmNew => 'Re-enter your 4-digit PIN to save',
      _PinStep.disableConfirm => 'Enter your current PIN to disable lock',
    };
  }

  void _triggerError(String message, {bool lock = false}) {
    HapticFeedback.heavyImpact();
    setState(() {
      _errorText = message;
      _digits = '';
      _busy = false;
      if (lock) _isLocked = true;
    });
    if (AppMotion.enabled(context)) {
      _shakeCtrl.forward(from: 0);
    }
  }

  Future<void> _handleDigit(String d) async {
    if (_busy || _isLocked || _digits.length >= _pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _errorText = null;
      _digits += d;
    });

    if (_digits.length == _pinLength) {
      setState(() => _busy = true);
      await Future<void>.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      await _submitPin(_digits);
    }
  }

  void _handleBackspace() {
    if (_busy || _isLocked || _digits.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorText = null;
      _digits = _digits.substring(0, _digits.length - 1);
    });
  }

  Future<void> _showPinExceededDialog(String backendMessage) async {
    if (!mounted) return;
    final allowMotion = AppMotion.enabled(context);

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'PIN Attempts Exceeded',
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration:
          allowMotion ? const Duration(milliseconds: 260) : Duration.zero,
      pageBuilder: (dialogContext, _, _) => PopScope(
        canPop: false,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 324,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF111827).withValues(alpha: 0.18),
                    blurRadius: 32,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0xFFFFF1E6),
                    child: const AppLucideIcon(
                      LucideGlyph.lock,
                      size: 24,
                      color: AppColors.accentOrange,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Too Many Wrong PINs',
                    style: AppTypography.sectionTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeInk,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please sign in with your username & password, or reset your PIN if you forgot it.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMuted.copyWith(
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryActionButton(
                          height: 46,
                          label: 'Forgot PIN',
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            _showResetPinWithPasswordDialog();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryActionButton(
                          height: 46,
                          label: 'Sign In',
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            if (widget.onForgotPin != null) {
                              widget.onForgotPin!();
                            } else {
                              widget.onSessionExpired?.call();
                            }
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
      ),
      transitionBuilder: (_, anim, _, child) {
        if (!allowMotion) return child;
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _showResetPinWithPasswordDialog() async {
    if (!mounted) return;
    final resetOk = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Reset PIN',
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => _ResetPinPasswordDialog(
        pinService: widget.pinService,
      ),
    );
    if (resetOk == true && mounted) {
      setState(() {
        _wrongAttempts = 0;
        _isLocked = false;
        _busy = false;
        _digits = '';
        _errorText = null;
        _step = _PinStep.enterNew;
      });
    }
  }

  Future<void> _handleWrongPin(String serverMessage) async {
    _wrongAttempts++;
    final remaining = _maxAttempts - _wrongAttempts;
    if (remaining <= 0) {
      _triggerError(
        'Too many wrong PIN attempts.',
        lock: true,
      );
      await _showPinExceededDialog(serverMessage);
      return;
    }
    final hasAttemptInfo = serverMessage.toLowerCase().contains('attempt') ||
        RegExp(r'\d').hasMatch(serverMessage);
    final displayMsg = hasAttemptInfo
        ? serverMessage
        : 'Wrong PIN. $remaining attempt${remaining == 1 ? '' : 's'} left.';
    _triggerError(displayMsg);
  }

  Future<void> _submitPin(String pin) async {
    switch (_step) {
      case _PinStep.unlock:
        final res = await widget.pinService.verifyPin(pin);
        if (!mounted) return;
        switch (res) {
          case PinVerifySuccess():
            _wrongAttempts = 0;
            HapticFeedback.mediumImpact();
            widget.onSuccess();
          case PinVerifyWrong(:final message):
            await _handleWrongPin(message);
          case PinVerifyLocked(:final message):
            _triggerError(message, lock: true);
            await _showPinExceededDialog(message);
          case PinVerifyRateLimited(:final message):
            _triggerError(message, lock: true);
            await _showPinExceededDialog(message);
          case PinVerifySessionExpired():
            setState(() => _busy = false);
            widget.onSessionExpired?.call();
          case PinVerifyError(:final message):
            _triggerError(message);
        }

      case _PinStep.verifyOld:
        final res = await widget.pinService.verifyPin(pin);
        if (!mounted) return;
        switch (res) {
          case PinVerifySuccess():
            _wrongAttempts = 0;
            setState(() {
              _step = _PinStep.enterNew;
              _digits = '';
              _errorText = null;
              _busy = false;
            });
          case PinVerifyWrong(:final message):
            await _handleWrongPin(message);
          case PinVerifyLocked(:final message):
            _triggerError(message, lock: true);
            await _showPinExceededDialog(message);
          case PinVerifyRateLimited(:final message):
            _triggerError(message, lock: true);
            await _showPinExceededDialog(message);
          case PinVerifySessionExpired():
            setState(() => _busy = false);
            widget.onSessionExpired?.call();
          case PinVerifyError(:final message):
            _triggerError(message);
        }

      case _PinStep.disableConfirm:
        try {
          await widget.pinService.disablePin(currentPin: pin);
          if (!mounted) return;
          HapticFeedback.mediumImpact();
          widget.onSuccess();
        } on PinLockedException catch (e) {
          if (!mounted) return;
          _triggerError(e.message, lock: true);
        } on AuthException catch (e) {
          if (!mounted) return;
          _triggerError(e.message);
        } on ValidationException catch (e) {
          if (!mounted) return;
          _triggerError(e.message);
        } catch (_) {
          if (!mounted) return;
          _triggerError('Unable to remove PIN. Try again.');
        }

      case _PinStep.enterNew:
        setState(() {
          _firstNewPin = pin;
          _step = _PinStep.confirmNew;
          _digits = '';
          _errorText = null;
          _busy = false;
        });

      case _PinStep.confirmNew:
        if (pin != _firstNewPin) {
          setState(() {
            _step = _PinStep.enterNew;
            _firstNewPin = '';
          });
          _triggerError("PINs didn't match. Please try again.");
          return;
        }
        try {
          await widget.pinService.setupPin(
            pin: pin,
            biometricEnabled: _bioAvailable ? _enableBiometric : false,
          );
          if (!mounted) return;
          HapticFeedback.mediumImpact();
          widget.onSuccess();
        } on AuthException {
          if (!mounted) return;
          setState(() => _busy = false);
          widget.onSessionExpired?.call();
        } on NetworkException catch (e) {
          if (!mounted) return;
          _triggerError(e.message);
        } catch (_) {
          if (!mounted) return;
          _triggerError('Failed to save PIN. Please try again.');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);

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
        backgroundColor: const Color(0xFFFAFBFD),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      // Top Bar: soft peach NMT badge left, floating white Skip pill right
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                        child: Row(
                          children: [
                            if (widget.onCancel != null)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: widget.onCancel,
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(0x0D111827),
                                        blurRadius: 14,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: const AppLucideIcon(
                                    LucideGlyph.x,
                                    size: 18,
                                    color: AppColors.homeInk,
                                  ),
                                ),
                              )
                            else
                              Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFEFE5),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'NMT',
                                  style: AppTypography.badge.copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFC2410C),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            if (widget.showSkip && widget.onSkip != null)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: widget.onSkip,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x0E111827),
                                        blurRadius: 18,
                                        offset: Offset(0, 6),
                                      ),
                                      BoxShadow(
                                        color: Color(0x05111827),
                                        blurRadius: 4,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'Skip for now',
                                    style: AppTypography.button.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFC2410C),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 2),

                      // Outer warm peach halo + inner pure white circle with burnt-orange lock
                      Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFEFE5),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFEA580C)
                                    .withValues(alpha: 0.12),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: AppLucideIcon(
                            LucideGlyph.lock,
                            size: 24,
                            strokeWidth: 2.0,
                            color: _isLocked
                                ? AppColors.critical
                                : const Color(0xFFC2410C),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Animated step title & subtitle
                      AnimatedSwitcher(
                        duration: allowMotion
                            ? const Duration(milliseconds: 220)
                            : Duration.zero,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Column(
                          key: ValueKey('$_step-$_isLocked'),
                          children: [
                            Text(
                              _title,
                              style: AppTypography.screenTitle.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF161B26),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 36),
                              child: Text(
                                _subtitle,
                                textAlign: TextAlign.center,
                                style: AppTypography.meta.copyWith(
                                  fontSize: 13,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Floating white pill container holding the 4 animated PIN dots
                      AnimatedBuilder(
                        animation: _shakeCtrl,
                        builder: (context, child) {
                          final dx = math.sin(_shakeCtrl.value * math.pi * 4) *
                              10.0 *
                              (1.0 - _shakeCtrl.value);
                          return Transform.translate(
                            offset: Offset(dx, 0),
                            child: child,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 15,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0F111827),
                                blurRadius: 24,
                                offset: Offset(0, 8),
                              ),
                              BoxShadow(
                                color: Color(0x05111827),
                                blurRadius: 5,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(_pinLength, (i) {
                              final filled = i < _digits.length;
                              final hasErr = _errorText != null;
                              return AnimatedContainer(
                                duration: allowMotion
                                    ? const Duration(milliseconds: 160)
                                    : Duration.zero,
                                curve: Curves.easeOutCubic,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 9),
                                width: 15,
                                height: 15,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: hasErr
                                      ? AppColors.critical
                                      : (filled
                                          ? const Color(0xFFC2410C)
                                          : const Color(0xFFE6E8EE)),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),

                      // Optional Face ID / Fingerprint toggle during PIN setup
                      if (_bioAvailable &&
                          (widget.mode == PinLockMode.setup ||
                              widget.mode == PinLockMode.change) &&
                          !_isLocked) ...[
                        const SizedBox(height: 16),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(
                            () => _enableBiometric = !_enableBiometric,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _enableBiometric
                                  ? const Color(0xFFFFEFE5)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A111827),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppLucideIcon(
                                  LucideGlyph.shieldCheck,
                                  size: 15,
                                  color: _enableBiometric
                                      ? const Color(0xFFC2410C)
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  _enableBiometric
                                      ? 'Face ID / Fingerprint On'
                                      : 'Enable Face ID / Fingerprint',
                                  style: AppTypography.badge.copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _enableBiometric
                                        ? const Color(0xFFC2410C)
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),
                      SizedBox(
                        height: 22,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: _busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFFC2410C),
                                  ),
                                )
                              : (_errorText != null
                                  ? Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),
                                      child: Text(
                                        _errorText!,
                                        key: ValueKey(_errorText),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.badge.copyWith(
                                          fontSize: 12,
                                          color: AppColors.critical,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink()),
                        ),
                      ),

                      const Spacer(flex: 2),

                      if (_isLocked)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(32, 0, 32, 36),
                          child: PrimaryActionButton(
                            label: 'Sign in with Password',
                            icon: LucideGlyph.lock,
                            onPressed: widget.onForgotPin,
                          ),
                        )
                      else ...[
                        // Floating white circular numeric keypad matching reference photo
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 42),
                          child: Column(
                            children: [
                              for (final row in const [
                                ['1', '2', '3'],
                                ['4', '5', '6'],
                                ['7', '8', '9'],
                              ]) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    for (final d in row)
                                      _PinKeypadCircle(
                                        label: d,
                                        onTap: () => _handleDigit(d),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                              ],
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  SizedBox(
                                    width: 72,
                                    height: 72,
                                    child: Center(
                                      child: widget.mode == PinLockMode.unlock
                                          ? (widget.biometricEnabled &&
                                                  _bioAvailable
                                              ? _PinIconCircle(
                                                  backgroundColor:
                                                      const Color(0xFFFFEFE5),
                                                  icon: LucideGlyph.shieldCheck,
                                                  iconColor:
                                                      const Color(0xFFC2410C),
                                                  onTap:
                                                      _triggerBiometricUnlock,
                                                )
                                              : (widget.onForgotPin != null
                                                  ? TextButton(
                                                      style:
                                                          TextButton.styleFrom(
                                                        padding:
                                                            EdgeInsets.zero,
                                                      ),
                                                      onPressed:
                                                          widget.onForgotPin,
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                          'Forgot?',
                                                          style: AppTypography
                                                              .badge
                                                              .copyWith(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: const Color(
                                                              0xFFC2410C,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : const SizedBox.shrink()))
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                  _PinKeypadCircle(
                                    label: '0',
                                    onTap: () => _handleDigit('0'),
                                  ),
                                  _PinBackspaceCircle(onTap: _handleBackspace),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (widget.mode == PinLockMode.unlock &&
                            widget.biometricEnabled &&
                            _bioAvailable &&
                            widget.onForgotPin != null) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: widget.onForgotPin,
                            child: Text(
                              'Forgot PIN? Sign in with Password',
                              style: AppTypography.badge.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFC2410C),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 26),
                      ],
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

class _PinKeypadCircle extends StatefulWidget {
  const _PinKeypadCircle({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_PinKeypadCircle> createState() => _PinKeypadCircleState();
}

class _PinKeypadCircleState extends State<_PinKeypadCircle> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && allowMotion) ? 0.91 : 1.0,
        duration:
            allowMotion ? const Duration(milliseconds: 100) : Duration.zero,
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _pressed ? const Color(0xFFFFEFE5) : Colors.white,
            boxShadow: [
              BoxShadow(
                color: _pressed
                    ? const Color(0xFFEA580C).withValues(alpha: 0.16)
                    : const Color(0x0E111827),
                blurRadius: _pressed ? 10 : 18,
                offset: const Offset(0, 6),
              ),
              const BoxShadow(
                color: Color(0x05111827),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: AppTypography.statValue.copyWith(
              fontSize: 25,
              fontWeight: FontWeight.w600,
              color: _pressed
                  ? const Color(0xFFC2410C)
                  : const Color(0xFF161B26),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinIconCircle extends StatefulWidget {
  const _PinIconCircle({
    required this.backgroundColor,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final Color backgroundColor;
  final LucideGlyph icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  State<_PinIconCircle> createState() => _PinIconCircleState();
}

class _PinIconCircleState extends State<_PinIconCircle> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && allowMotion) ? 0.90 : 1.0,
        duration:
            allowMotion ? const Duration(milliseconds: 100) : Duration.zero,
        curve: Curves.easeOut,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.backgroundColor,
          ),
          alignment: Alignment.center,
          child: AppLucideIcon(
            widget.icon,
            size: 23,
            strokeWidth: 2.0,
            color: widget.iconColor,
          ),
        ),
      ),
    );
  }
}

/// Soft warm peach circle with a custom-drawn rounded backspace keycap icon
/// matching the exact bottom-right button in the reference photo.
class _PinBackspaceCircle extends StatefulWidget {
  const _PinBackspaceCircle({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_PinBackspaceCircle> createState() => _PinBackspaceCircleState();
}

class _PinBackspaceCircleState extends State<_PinBackspaceCircle> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: (_pressed && allowMotion) ? 0.90 : 1.0,
        duration:
            allowMotion ? const Duration(milliseconds: 100) : Duration.zero,
        curve: Curves.easeOut,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                _pressed ? const Color(0xFFFFE1CE) : const Color(0xFFFFEFE5),
          ),
          alignment: Alignment.center,
          child: const CustomPaint(
            size: Size(22, 18),
            painter: _BackspaceKeycapPainter(color: Color(0xFFC2410C)),
          ),
        ),
      ),
    );
  }
}

class _BackspaceKeycapPainter extends CustomPainter {
  const _BackspaceKeycapPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.34, h * 0.12)
      ..lineTo(w * 0.88, h * 0.12)
      ..quadraticBezierTo(w * 0.96, h * 0.12, w * 0.96, h * 0.24)
      ..lineTo(w * 0.96, h * 0.76)
      ..quadraticBezierTo(w * 0.96, h * 0.88, w * 0.88, h * 0.88)
      ..lineTo(w * 0.34, h * 0.88)
      ..lineTo(w * 0.05, h * 0.50)
      ..close();

    canvas.drawPath(path, paint);

    // Inner X
    canvas.drawLine(
      Offset(w * 0.49, h * 0.35),
      Offset(w * 0.75, h * 0.65),
      paint,
    );
    canvas.drawLine(
      Offset(w * 0.75, h * 0.35),
      Offset(w * 0.49, h * 0.65),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BackspaceKeycapPainter old) =>
      old.color != color;
}

class _ResetPinPasswordDialog extends StatefulWidget {
  const _ResetPinPasswordDialog({required this.pinService});

  final PinLockService pinService;

  @override
  State<_ResetPinPasswordDialog> createState() =>
      _ResetPinPasswordDialogState();
}

class _ResetPinPasswordDialogState extends State<_ResetPinPasswordDialog> {
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _errorMsg;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pwd = _passwordCtrl.text.trim();
    if (pwd.isEmpty) {
      setState(() => _errorMsg = 'Enter your password');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    try {
      await widget.pinService.disablePin(password: pwd);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 324,
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF111827).withValues(alpha: 0.18),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reset Quick PIN',
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homeInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your account password to clear the old PIN and set a new one.',
                  style: AppTypography.bodyMuted.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  autofocus: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    hintText: 'Account password',
                    errorText: _errorMsg,
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: AppLucideIcon(
                        _obscure ? LucideGlyph.eye : LucideGlyph.eyeOff,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryActionButton(
                        height: 44,
                        label: 'Cancel',
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryActionButton(
                        height: 44,
                        label: 'Reset PIN',
                        isLoading: _submitting,
                        onPressed: _submitting ? null : _submit,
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
  }
}
