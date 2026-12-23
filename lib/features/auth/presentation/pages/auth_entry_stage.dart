import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';
import 'package:flutter_application_1/core/widgets/orbital_brand_logo.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/login_page.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/splash_page.dart';

/// Shared dark-grid stage that coordinates a smooth hero-like morph of the
/// animated [OrbitalBrandLogo] from [SplashPage] to [LoginPage] while keeping
/// orbital rotation continuous.
class AuthEntryStage extends StatefulWidget {
  const AuthEntryStage({
    super.key,
    required this.isSplash,
  });

  final bool isSplash;

  @override
  State<AuthEntryStage> createState() => _AuthEntryStageState();
}

class _AuthEntryStageState extends State<AuthEntryStage>
    with TickerProviderStateMixin {
  late final OrbitalLogoDrivers _drivers;
  late final AnimationController _transitionCtrl;

  final GlobalKey _stageKey = GlobalKey();
  final GlobalKey _splashLogoKey = GlobalKey();
  final GlobalKey _loginLogoKey = GlobalKey();

  Rect? _splashLogoRect;
  bool _isTransitioning = false;
  bool _cameFromSplash = false;

  @override
  void initState() {
    super.initState();
    _drivers = OrbitalLogoDrivers(this);
    _transitionCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener(_onTransitionStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowMotion = AppMotion.enabled(context);
    _drivers.setAnimating(allowMotion);
    if (!allowMotion && _isTransitioning) {
      _transitionCtrl.value = 1.0;
      _isTransitioning = false;
    }
  }

  @override
  void didUpdateWidget(covariant AuthEntryStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSplash && !widget.isSplash) {
      final measuredStart = _measureSlotRect(_splashLogoKey);
      final allowMotion = AppMotion.enabled(context);
      _cameFromSplash = true;
      if (allowMotion && measuredStart != null) {
        _splashLogoRect = measuredStart;
        _isTransitioning = true;
        _transitionCtrl.forward(from: 0);
      } else {
        _transitionCtrl.value = 1.0;
        _isTransitioning = false;
      }
    } else if (!oldWidget.isSplash && widget.isSplash) {
      _transitionCtrl.reset();
      _isTransitioning = false;
      _cameFromSplash = false;
      _splashLogoRect = null;
    }
  }

  void _onTransitionStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted && _isTransitioning) {
      setState(() {
        _isTransitioning = false;
      });
    }
  }

  Rect? _measureSlotRect(GlobalKey slotKey) {
    final stageObj = _stageKey.currentContext?.findRenderObject();
    final slotObj = slotKey.currentContext?.findRenderObject();
    if (stageObj is! RenderBox ||
        slotObj is! RenderBox ||
        !stageObj.hasSize ||
        !slotObj.hasSize ||
        !stageObj.attached ||
        !slotObj.attached) {
      return null;
    }
    final topLeft = slotObj.localToGlobal(Offset.zero, ancestor: stageObj);
    return topLeft & slotObj.size;
  }

  @override
  void dispose() {
    _transitionCtrl
      ..removeStatusListener(_onTransitionStatus)
      ..dispose();
    _drivers.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          widget.isSplash ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: OrbitalBrandScope(
        drivers: _drivers,
        child: DarkGridBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final defaultEndRect = Rect.fromLTWH(
              (constraints.maxWidth - LoginPage.logoSize) / 2,
              topPad + LoginPage.logoTopOffset,
              LoginPage.logoSize,
              LoginPage.logoSize,
            );

            return Stack(
              key: _stageKey,
              fit: StackFit.expand,
              children: [
                if (widget.isSplash)
                  SplashPage(
                    key: const ValueKey('splash-stage'),
                    showBackground: false,
                    showLogo: true,
                    logoSlotKey: _splashLogoKey,
                  )
                else ...[
                  if (_isTransitioning)
                    IgnorePointer(
                      child: SplashPage(
                        key: const ValueKey('splash-stage-exiting'),
                        showBackground: false,
                        showLogo: false,
                        exitAnimation: _transitionCtrl,
                      ),
                    ),
                  LoginPage(
                    key: const ValueKey('login-stage'),
                    showBackground: false,
                    showLogo: !_isTransitioning,
                    animateLogoEntry: !_cameFromSplash,
                    logoSlotKey: _loginLogoKey,
                    transitionAnimation:
                        _cameFromSplash ? _transitionCtrl : null,
                  ),
                  if (_isTransitioning && _splashLogoRect != null)
                    AnimatedBuilder(
                      animation: _transitionCtrl,
                      builder: (context, _) {
                        final curvedT = const Cubic(0.32, 0.0, 0.18, 1.0)
                            .transform(_transitionCtrl.value);
                        final endRect =
                            _measureSlotRect(_loginLogoKey) ?? defaultEndRect;
                        final currentRect = Rect.lerp(
                          _splashLogoRect!,
                          endRect,
                          curvedT,
                        )!;
                        final currentSize = lerpDouble(
                          SplashPage.logoSize,
                          LoginPage.logoSize,
                          curvedT,
                        )!;
                        final currentDisc = lerpDouble(
                          SplashPage.logoDiscSize,
                          LoginPage.logoDiscSize,
                          curvedT,
                        )!;
                        final currentAsset = lerpDouble(
                          SplashPage.logoAssetWidth,
                          LoginPage.logoAssetWidth,
                          curvedT,
                        )!;
                        return Positioned.fromRect(
                          rect: currentRect,
                          child: IgnorePointer(
                            child: OrbitalBrandLogo(
                              size: currentSize,
                              discSize: currentDisc,
                              logoWidth: currentAsset,
                              animateEntry: false,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
  }
}
