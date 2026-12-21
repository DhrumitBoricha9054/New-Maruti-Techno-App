import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_spacing.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';

/// Modern dark-header + white-sheet login screen matching the redesign mockup.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController(text: 'elena.vance@oaklandhub.io');
  final _passwordController = TextEditingController(text: 'hub2026');

  bool _obscurePassword = true;
  String _selectedHub = 'Oakland Hub';
  int _shakeSeed = 0;

  static const _hubs = ['Oakland Hub', 'San Jose Hub', 'Seattle Hub'];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
          AuthLoginSubmitted(
            email: _emailController.text,
            password: _passwordController.text,
            hubName: _selectedHub,
          ),
        );
  }

  void _showForgotPasswordSheet() {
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
                Text('Shift Passcode Help', style: AppTypography.sectionTitle),
                const SizedBox(height: 6),
                Text(
                  'Use Elena Vance\'s demo operator credentials or contact your hub supervisor for a reset.',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: 16),
                PrimaryActionButton(
                  label: 'Fill Demo Operator Credentials',
                  onPressed: () {
                    setState(() {
                      _emailController.text = 'elena.vance@oaklandhub.io';
                      _passwordController.text = 'hub2026';
                      _selectedHub = 'Oakland Hub';
                    });
                    Navigator.of(sheetContext).pop();
                  },
                ),
                const SizedBox(height: 10),
                SecondaryActionButton(
                  label: 'Close',
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _cycleHub() {
    final nextIndex = (_hubs.indexOf(_selectedHub) + 1) % _hubs.length;
    setState(() => _selectedHub = _hubs[nextIndex]);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure) {
          setState(() => _shakeSeed = state.errorTick);
        }
      },
      builder: (context, state) {
        final isSubmitting = state.status == AuthStatus.submitting;

        return Scaffold(
          backgroundColor: AppColors.darkCard,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const UseAnimationIcon(
                          type: UseAnimType.codesandbox,
                          size: 30,
                          color: Colors.white,
                        ),
                      )
                          .animate()
                          .scale(
                            begin: const Offset(0.85, 0.85),
                            end: const Offset(1, 1),
                            duration: 360.ms,
                            curve: Curves.easeOutBack,
                          )
                          .fadeIn(duration: 300.ms),
                      const SizedBox(height: 22),
                      Text(
                        'Welcome back',
                        style: AppTypography.screenTitle.copyWith(
                          color: Colors.white,
                          fontSize: 28,
                          letterSpacing: -0.7,
                        ),
                      ).animate().fadeIn(delay: 80.ms, duration: 350.ms),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _cycleHub,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Sign in to $_selectedHub',
                              style: AppTypography.bodyMuted.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.swap_horiz_rounded,
                              size: 16,
                              color: AppColors.accentOrange,
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: 140.ms, duration: 350.ms),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight - 48,
                              ),
                              child: IntrinsicHeight(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Employee ID or email',
                                      style: AppTypography.meta.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.background,
                                        hintText: 'Enter your ID or email',
                                        prefixIcon: Icon(
                                          Icons.person_outline_rounded,
                                          size: 20,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Password',
                                      style: AppTypography.meta.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _submit(),
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor: AppColors.background,
                                        hintText: 'Enter your password',
                                        prefixIcon: const Padding(
                                          padding: EdgeInsets.all(13),
                                          child: UseAnimationIcon(
                                            type: UseAnimType.lock,
                                            size: 20,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        suffixIcon: IconButton(
                                          onPressed: () {
                                            setState(
                                              () => _obscurePassword = !_obscurePassword,
                                            );
                                          },
                                          icon: UseAnimationIcon(
                                            type: UseAnimType.visibility,
                                            size: 22,
                                            color: AppColors.textSecondary,
                                            progress: _obscurePassword ? 0.0 : 1.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _showForgotPasswordSheet,
                                        style: TextButton.styleFrom(
                                          minimumSize: const Size(
                                            AppSpacing.minTouchTarget,
                                            38,
                                          ),
                                          foregroundColor: AppColors.primary,
                                        ),
                                        child: Text(
                                          'Forgot password?',
                                          style: AppTypography.meta.copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (state.status == AuthStatus.failure &&
                                        state.errorMessage != null) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        key: ValueKey('err-$_shakeSeed'),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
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
                                                state.errorMessage!,
                                                style: AppTypography.meta.copyWith(
                                                  color: AppColors.critical,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ).animate().shakeX(
                                            hz: 4,
                                            amount: 5,
                                            duration: 360.ms,
                                          ),
                                    ],
                                    const SizedBox(height: 14),
                                    PrimaryActionButton(
                                      label: 'Sign in',
                                      icon: Icons.login_rounded,
                                      isLoading: isSubmitting,
                                      onPressed: _submit,
                                    ),
                                    const Spacer(),
                                    const SizedBox(height: 24),
                                    Center(
                                      child: Text(
                                        'Need access? Contact your warehouse manager.',
                                        textAlign: TextAlign.center,
                                        style: AppTypography.meta,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 140.ms, duration: 360.ms)
                      .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
