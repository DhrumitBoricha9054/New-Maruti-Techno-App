import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/orbital_brand_logo.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';

/// Dark orbital header + dome-topped white form login screen connected to `/api/auth/login`.
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.showBackground = true,
    this.showLogo = true,
    this.animateLogoEntry = true,
    this.logoSlotKey,
    this.transitionAnimation,
  });

  static const double logoSize = 176;
  static const double logoDiscSize = 116;
  static const double logoAssetWidth = 84;
  static const double logoTopOffset = 28;

  final bool showBackground;
  final bool showLogo;
  final bool animateLogoEntry;
  final Key? logoSlotKey;
  final Animation<double>? transitionAnimation;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  int _shakeSeed = 0;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
          AuthLoginSubmitted(
            username: _usernameController.text,
            password: _passwordController.text,
          ),
        );
  }

  void _showForgotPasswordSheet() {
    showWarehouseBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WarehouseSheetHeader(
              title: 'Password Reset',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            const SizedBox(height: 6),
            Text(
              'Contact your New Maruti Techno administrator to reset your account password from User Management.',
              style: AppTypography.bodyMuted,
            ),
            const SizedBox(height: 16),
            PrimaryActionButton(
              label: 'Got it',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure) {
          setState(() => _shakeSeed = state.errorTick);
        }
      },
      builder: (context, state) {
        final isSubmitting = state.status == AuthStatus.submitting;
        final size = MediaQuery.sizeOf(context);
        final topPad = MediaQuery.paddingOf(context).top;
        final domeWidth = size.width * 0.56;

        Widget domeSheet = Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.elliptical(domeWidth, 56),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 40,
                offset: const Offset(0, -12),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(24, 38, 24, 0),
          child: SafeArea(
            top: false,
            maintainBottomViewPadding: true,
            minimum: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sign in',
                  style: AppTypography.sectionTitle.copyWith(
                    fontSize: 17,
                    letterSpacing: -0.17,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Use your assigned warehouse username.',
                  style: AppTypography.bodyMuted.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                Text('Username', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                _LoginField(
                  controller: _usernameController,
                  icon: LucideGlyph.user,
                  hintText: 'Enter your username',
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                Text('Password', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                _LoginField(
                  controller: _passwordController,
                  icon: LucideGlyph.lock,
                  hintText: 'Enter your password',
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  suffix: SizedBox(
                    width: 46,
                    height: 46,
                    child: IconButton(
                      onPressed: () {
                        setState(
                          () => _obscurePassword = !_obscurePassword,
                        );
                      },
                      tooltip: 'Show or hide password',
                      icon: AppLucideIcon(
                        _obscurePassword
                            ? LucideGlyph.eye
                            : LucideGlyph.eyeOff,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _showForgotPasswordSheet,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(AppSpacing.minTouchTarget, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      foregroundColor: AppColors.primary,
                    ),
                    child: Text(
                      'Forgot password?',
                      style: AppTypography.button.copyWith(
                        fontSize: 12.5,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                if (state.status == AuthStatus.failure &&
                    state.errorMessage != null) ...[
                  const SizedBox(height: 6),
                  _ErrorNotice(
                    key: ValueKey('err-$_shakeSeed'),
                    message: state.errorMessage!,
                    animate: motion,
                  ),
                ],
                const SizedBox(height: 10),
                PrimaryActionButton(
                  label: 'Login',
                  trailingIcon: LucideGlyph.arrowRight,
                  height: AppSpacing.loginTouchTarget,
                  borderRadius: 999,
                  textStyle: AppTypography.loginButton,
                  shadowColor: AppColors.accentOrange.withValues(alpha: 0.34),
                  isLoading: isSubmitting,
                  onPressed: _submit,
                ),
                const Spacer(),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'Need access? Contact your warehouse manager.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMuted,
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );

        final transitionAnim = widget.transitionAnimation;
        if (motion && transitionAnim != null) {
          domeSheet = AnimatedBuilder(
            animation: transitionAnim,
            builder: (context, child) {
              final t = const Interval(
                0.18,
                0.95,
                curve: Cubic(0.22, 1.0, 0.36, 1.0),
              ).transform(transitionAnim.value);
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: FractionalTranslation(
                  translation: Offset(0, 0.08 * (1.0 - t)),
                  child: child,
                ),
              );
            },
            child: domeSheet,
          );
        } else if (motion) {
          domeSheet = domeSheet
              .animate()
              .fadeIn(duration: 700.ms, curve: const Cubic(0.2, 0.8, 0.2, 1))
              .slideY(
                begin: 0.06,
                end: 0,
                duration: 700.ms,
                curve: const Cubic(0.2, 0.8, 0.2, 1),
              );
        }

        final Widget logoSlot = widget.showLogo
            ? KeyedSubtree(
                key: widget.logoSlotKey,
                child: OrbitalBrandLogo(
                  size: LoginPage.logoSize,
                  discSize: LoginPage.logoDiscSize,
                  logoWidth: LoginPage.logoAssetWidth,
                  animateEntry: widget.animateLogoEntry,
                ),
              )
            : SizedBox.square(
                key: widget.logoSlotKey,
                dimension: LoginPage.logoSize,
              );

        Widget headerCopy = Column(
          children: [
            Text(
              'Welcome back',
              textAlign: TextAlign.center,
              style: AppTypography.authHeroTitle,
            ),
            const SizedBox(height: 4),
            Text(
              'Login to continue managing your warehouse.',
              textAlign: TextAlign.center,
              style: AppTypography.appBarSubtitle,
            ),
          ],
        );

        if (motion && transitionAnim != null) {
          headerCopy = AnimatedBuilder(
            animation: transitionAnim,
            builder: (context, child) {
              final t = const Interval(
                0.28,
                0.88,
                curve: Curves.easeOutCubic,
              ).transform(transitionAnim.value);
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 14 * (1.0 - t)),
                  child: child,
                ),
              );
            },
            child: headerCopy,
          );
        }

        final bottomPad = MediaQuery.paddingOf(context).bottom;
        final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        final hasError =
            state.status == AuthStatus.failure && state.errorMessage != null;
        final hasLargeText = MediaQuery.textScalerOf(context).scale(14) > 16.5;
        final requiredHeight = 716.0 +
            topPad +
            (bottomPad > 12 ? bottomPad : 12.0) +
            (hasError ? 56.0 : 0.0);

        final Widget bodyContent = LayoutBuilder(
          builder: (context, constraints) {
            final needsScroll = isKeyboardOpen ||
                hasLargeText ||
                constraints.maxHeight < requiredHeight;
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: needsScroll
                  ? const BouncingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          topPad + LoginPage.logoTopOffset,
                          24,
                          22,
                        ),
                        child: Column(
                          children: [
                            logoSlot,
                            const SizedBox(height: 16),
                            headerCopy,
                          ],
                        ),
                      ),
                      Expanded(child: domeSheet),
                    ],
                  ),
                ),
              ),
            );
          },
        );

        return Scaffold(
          backgroundColor:
              widget.showBackground ? AppColors.darkBase : Colors.transparent,
          body: widget.showBackground
              ? DarkGridBackdrop(child: bodyContent)
              : bodyContent,
        );
      },
    );
  }
}

class _LoginField extends StatefulWidget {
  const _LoginField({
    required this.controller,
    required this.icon,
    required this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final LucideGlyph icon;
  final String hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  State<_LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<_LoginField> {
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.enabled(context);

    return AnimatedContainer(
      duration: motion ? const Duration(milliseconds: 200) : Duration.zero,
      curve: Curves.easeOut,
      height: AppSpacing.loginTouchTarget,
      padding: EdgeInsets.only(left: 10, right: widget.suffix != null ? 4 : 12),
      decoration: BoxDecoration(
        color: _focused ? AppColors.surface : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _focused ? AppColors.accentOrange : Colors.transparent,
          width: 1.4,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: AppColors.accentOrange.withValues(alpha: 0.14),
                  blurRadius: 0,
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: AppLucideIcon(
              widget.icon,
              size: 17,
              color: AppColors.accentOrange,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              focusNode: _focusNode,
              controller: widget.controller,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              onSubmitted: widget.onSubmitted,
              style: AppTypography.loginInput,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: AppTypography.loginInput.copyWith(
                  color: AppColors.textTertiary,
                ),
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          if (widget.suffix != null) widget.suffix!,
        ],
      ),
    );
  }
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({
    super.key,
    required this.message,
    required this.animate,
  });

  final String message;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.criticalTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const UseAnimationIcon(
            type: UseAnimType.alertCircle,
            size: 18,
            color: AppColors.critical,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTypography.meta.copyWith(
                color: AppColors.critical,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (!animate) return box;
    return box.animate().shakeX(hz: 4, amount: 5, duration: 360.ms);
  }
}
