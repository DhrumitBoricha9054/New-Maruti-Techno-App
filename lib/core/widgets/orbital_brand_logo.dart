import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_colors.dart';
import 'package:flutter_application_1/core/utils/app_motion.dart';

/// Dark radial-gradient background (#3B2015 -> #131418 at 62%) with 40px subtle grid lines.
class DarkGridBackdrop extends StatelessWidget {
  const DarkGridBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppColors.darkScreenGradient,
      ),
      child: CustomPaint(
        painter: const _GridLinesPainter(),
        child: child,
      ),
    );
  }
}

class _GridLinesPainter extends CustomPainter {
  const _GridLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 40.0;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridLinesPainter oldDelegate) => false;
}

/// Shared continuous orbital animation drivers so the logo keeps spinning
/// without phase jumps across splash-to-login transitions.
class OrbitalLogoDrivers {
  OrbitalLogoDrivers(TickerProvider vsync)
      : outerArc = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 3400),
        ),
        innerArc = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 5000),
        ),
        dashed = AnimationController(
          vsync: vsync,
          duration: const Duration(seconds: 30),
        ),
        pulse = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 2600),
        );

  final AnimationController outerArc;
  final AnimationController innerArc;
  final AnimationController dashed;
  final AnimationController pulse;

  bool _animating = false;

  void setAnimating(bool enabled) {
    if (enabled && !_animating) {
      _animating = true;
      outerArc.repeat();
      innerArc.repeat();
      dashed.repeat();
      pulse.repeat(reverse: true);
    } else if (!enabled && _animating) {
      _animating = false;
      outerArc.stop();
      innerArc.stop();
      dashed.stop();
      pulse.stop();
    }
  }

  void dispose() {
    outerArc.dispose();
    innerArc.dispose();
    dashed.dispose();
    pulse.dispose();
  }
}

/// Provides [OrbitalLogoDrivers] down the widget tree so multiple
/// [OrbitalBrandLogo] instances stay phase-synchronized.
class OrbitalBrandScope extends InheritedWidget {
  const OrbitalBrandScope({
    super.key,
    required this.drivers,
    required super.child,
  });

  final OrbitalLogoDrivers drivers;

  static OrbitalLogoDrivers? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<OrbitalBrandScope>()
        ?.drivers;
  }

  @override
  bool updateShouldNotify(OrbitalBrandScope oldWidget) =>
      drivers != oldWidget.drivers;
}

/// Animated orbital NMT logo matching Splash (200px), Login (176px), and Loading (210px).
class OrbitalBrandLogo extends StatefulWidget {
  const OrbitalBrandLogo({
    super.key,
    required this.size,
    required this.discSize,
    required this.logoWidth,
    this.animateEntry = true,
  });

  final double size;
  final double discSize;
  final double logoWidth;
  final bool animateEntry;

  @override
  State<OrbitalBrandLogo> createState() => _OrbitalBrandLogoState();
}

class _OrbitalBrandLogoState extends State<OrbitalBrandLogo>
    with TickerProviderStateMixin {
  OrbitalLogoDrivers? _localDrivers;
  OrbitalLogoDrivers? _activeDrivers;
  late final AnimationController _popCtrl;
  bool _hasPopped = false;

  @override
  void initState() {
    super.initState();
    _popCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
      value: widget.animateEntry ? 0.0 : 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scopedDrivers = OrbitalBrandScope.maybeOf(context);
    if (scopedDrivers != null) {
      _activeDrivers = scopedDrivers;
    } else {
      _localDrivers ??= OrbitalLogoDrivers(this);
      _activeDrivers = _localDrivers;
    }

    final allowMotion = AppMotion.enabled(context);
    _localDrivers?.setAnimating(allowMotion);

    if (allowMotion) {
      if (widget.animateEntry && !_hasPopped) {
        _hasPopped = true;
        _popCtrl.forward(from: 0);
      } else if (!widget.animateEntry) {
        _popCtrl.value = 1.0;
      }
    } else {
      _popCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _localDrivers?.dispose();
    _popCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allowMotion = AppMotion.enabled(context);
    final size = widget.size;
    final drivers = _activeDrivers!;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Glow pulse (-18% inset => 1.36 * size)
          Positioned(
            left: -size * 0.18,
            top: -size * 0.18,
            width: size * 1.36,
            height: size * 1.36,
            child: AnimatedBuilder(
              animation: drivers.pulse,
              builder: (context, child) {
                final t = allowMotion
                    ? Curves.easeInOut.transform(drivers.pulse.value)
                    : 0.5;
                final scale = 0.92 + (1.05 - 0.92) * t;
                final opacity = 0.45 + (1.0 - 0.45) * t;
                return Transform.scale(
                  scale: scale,
                  child: Opacity(opacity: opacity, child: child),
                );
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accentOrange.withValues(alpha: 0.30),
                      AppColors.accentOrange.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.62],
                  ),
                ),
              ),
            ),
          ),

          // Dashed outer ring (30s reversed)
          AnimatedBuilder(
            animation: drivers.dashed,
            builder: (context, child) {
              return Transform.rotate(
                angle: allowMotion ? -drivers.dashed.value * 2 * math.pi : 0,
                child: child,
              );
            },
            child: CustomPaint(
              size: Size.square(size),
              painter: _DashedCirclePainter(
                color: AppColors.accentOrange.withValues(alpha: 0.40),
              ),
            ),
          ),

          // Outer arc (3.4s linear, 3px)
          AnimatedBuilder(
            animation: drivers.outerArc,
            builder: (context, child) {
              return Transform.rotate(
                angle: allowMotion ? drivers.outerArc.value * 2 * math.pi : 0.4,
                child: child,
              );
            },
            child: CustomPaint(
              size: Size.square(size),
              painter: const _OrbitalArcPainter(
                strokeWidth: 3.0,
                opacity: 1.0,
              ),
            ),
          ),

          // Inner subtle static border ring (inset 9%)
          SizedBox.square(
            dimension: size * 0.82,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.09),
                  width: 1,
                ),
              ),
            ),
          ),

          // Inner arc (inset 15% => 0.70 * size, 5s reversed, 2px, 60% opacity)
          AnimatedBuilder(
            animation: drivers.innerArc,
            builder: (context, child) {
              return Transform.rotate(
                angle: allowMotion ? -drivers.innerArc.value * 2 * math.pi : -0.6,
                child: child,
              );
            },
            child: CustomPaint(
              size: Size.square(size * 0.70),
              painter: const _OrbitalArcPainter(
                strokeWidth: 2.0,
                opacity: 0.60,
              ),
            ),
          ),

          // Center dark disc with pop-in (1.2s ease-out)
          AnimatedBuilder(
            animation: _popCtrl,
            builder: (context, child) {
              final t = allowMotion
                  ? Curves.easeOut.transform(_popCtrl.value)
                  : 1.0;
              final scale = 0.9 + 0.1 * t;
              final opacity = 0.6 + 0.4 * t;
              return Transform.scale(
                scale: scale,
                child: Opacity(opacity: opacity, child: child),
              );
            },
            child: Container(
              width: widget.discSize,
              height: widget.discSize,
              decoration: BoxDecoration(
                color: AppColors.logoDisc,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.50),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Image.asset(
                'assets/images/nmt_logo.png',
                width: widget.logoWidth,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 - 0.5;
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const dashCount = 48;
    const step = (2 * math.pi) / dashCount;
    for (int i = 0; i < dashCount; i++) {
      final start = i * step;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        step * 0.5,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _OrbitalArcPainter extends CustomPainter {
  const _OrbitalArcPainter({
    required this.strokeWidth,
    required this.opacity,
  });

  final double strokeWidth;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 - strokeWidth / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // 90-degree (25%) sweep ending at angle 0 (rightmost point)
    const startAngle = -math.pi / 2;
    const sweepAngle = math.pi / 2;

    final shader = SweepGradient(
      startAngle: 0,
      endAngle: sweepAngle,
      colors: [
        AppColors.accentOrange.withValues(alpha: 0.0),
        AppColors.accentOrange.withValues(alpha: 0.15 * opacity),
        AppColors.accentOrange.withValues(alpha: opacity),
      ],
      stops: const [0.0, 0.12, 1.0],
      transform: const GradientRotation(startAngle),
    ).createShader(rect);

    final arcPaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

    // Leading glowing orb dot at angle 0 (right edge)
    final dotCenter = Offset(center.dx + radius, center.dy);
    final glowPaint = Paint()
      ..color = AppColors.accentOrange.withValues(alpha: 0.65 * opacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(dotCenter, 4.5, glowPaint);

    final dotPaint = Paint()
      ..color = AppColors.accentOrange.withValues(alpha: opacity);
    canvas.drawCircle(dotCenter, 4.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _OrbitalArcPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth || oldDelegate.opacity != opacity;
}
