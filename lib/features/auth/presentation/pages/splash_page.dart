import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/widgets/use_animation_icon.dart';

/// Animated warehouse splash screen matching the dark-navy Oakland Hub redesign.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkCard,
      body: SafeArea(
        child: SizedBox.expand(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const UseAnimationIcon(
                          type: UseAnimType.codesandbox,
                          size: 46,
                          color: Colors.white,
                          repeat: true,
                        ),
                      )
                          .animate()
                          .scale(
                            begin: const Offset(0.75, 0.75),
                            end: const Offset(1, 1),
                            duration: 500.ms,
                            curve: Curves.easeOutBack,
                          )
                          .fadeIn(duration: 380.ms),
                      const SizedBox(height: 24),
                      Text(
                        'Warehouse',
                        textAlign: TextAlign.center,
                        style: AppTypography.screenTitle.copyWith(
                          color: Colors.white,
                          fontSize: 26,
                          letterSpacing: -0.6,
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 150.ms, duration: 380.ms)
                          .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
                      const SizedBox(height: 6),
                      Text(
                        'Inventory & Dispatch',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMuted.copyWith(
                          color: Colors.white70,
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 250.ms, duration: 380.ms)
                          .slideY(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 140,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: const LinearProgressIndicator(
                            minHeight: 4,
                            backgroundColor: AppColors.darkCardTrack,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.accentOrange,
                            ),
                          ),
                        ),
                      ).animate().fadeIn(delay: 320.ms, duration: 300.ms),
                      const SizedBox(height: 12),
                      Text(
                        'Loading Oakland Hub',
                        textAlign: TextAlign.center,
                        style: AppTypography.meta.copyWith(color: Colors.white60),
                      ).animate().fadeIn(delay: 380.ms, duration: 300.ms),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
