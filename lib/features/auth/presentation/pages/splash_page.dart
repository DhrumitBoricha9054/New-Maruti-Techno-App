import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/theme/app_typography.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/orbital_brand_logo.dart';

/// Animated NMT splash screen matching `06_splash.html` and the redesign specification.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.showBackground = true,
    this.showLogo = true,
    this.logoSlotKey,
    this.exitAnimation,
  });

  static const double logoSize = 200;
  static const double logoDiscSize = 132;
  static const double logoAssetWidth = 96;

  final bool showBackground;
  final bool showLogo;
  final Key? logoSlotKey;
  final Animation<double>? exitAnimation;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loaderCtrl;

  @override
  void initState() {
    super.initState();
    _loaderCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.enabled(context)) {
      _loaderCtrl.repeat();
    } else {
      _loaderCtrl.stop();
      _loaderCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _loaderCtrl.dispose();
    super.dispose();
  }

  Widget _fadeForExit(Widget child, {double slideY = 12}) {
    final anim = widget.exitAnimation;
    if (anim == null) return child;
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) {
        final t = const Interval(0.0, 0.36, curve: Curves.easeOut)
            .transform(anim.value);
        return Opacity(
          opacity: (1.0 - t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, slideY * t),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);

    final Widget logoSlot = widget.showLogo
        ? KeyedSubtree(
            key: widget.logoSlotKey,
            child: const OrbitalBrandLogo(
              size: SplashPage.logoSize,
              discSize: SplashPage.logoDiscSize,
              logoWidth: SplashPage.logoAssetWidth,
            ),
          )
        : SizedBox.square(
            key: widget.logoSlotKey,
            dimension: SplashPage.logoSize,
          );

    final Widget content = SafeArea(
      child: SizedBox.expand(
        child: Column(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  logoSlot,
                  const SizedBox(height: 36),
                  _fadeForExit(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.24,
                              height: 1.35,
                              color: Colors.white,
                            ),
                            children: const [
                              TextSpan(text: 'New Maruti '),
                              TextSpan(
                                text: 'Techno',
                                style: TextStyle(color: AppColors.accentOrange),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'PLATING PROCESS',
                          textAlign: TextAlign.center,
                          style: AppTypography.platingProcess,
                        ),
                      ],
                    ),
                    slideY: 10,
                  ),
                ],
              ),
            ),
            _fadeForExit(
              Padding(
                padding: const EdgeInsets.only(bottom: 64),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 120,
                      height: 4,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: AnimatedBuilder(
                        animation: _loaderCtrl,
                        builder: (context, _) {
                          final t = allowMotion
                              ? Curves.easeInOut.transform(_loaderCtrl.value)
                              : 1.0;
                          final width = 120 * (0.08 + 0.92 * t);
                          return Container(
                            width: width,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.accentOrange,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Loading New Maruti Techno',
                      textAlign: TextAlign.center,
                      style: AppTypography.searchInput.copyWith(
                        color: AppColors.splashSubtext,
                      ),
                    ),
                  ],
                ),
              ),
              slideY: 14,
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor:
          widget.showBackground ? AppColors.darkBase : Colors.transparent,
      body: widget.showBackground ? DarkGridBackdrop(child: content) : content,
    );
  }
}
