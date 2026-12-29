import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Enum of Lucide line icons used across the warehouse redesign (24x24 viewBox).
enum LucideGlyph {
  home,
  arrowDownToLine,
  truck,
  boxes,
  plus,
  x,
  bell,
  search,
  scanLine,
  qrCode,
  package,
  packagePlus,
  package2,
  shieldCheck,
  checkCircle2,
  check,
  alertTriangle,
  chevronLeft,
  chevronRight,
  zap,
  slidersHorizontal,
  ruler,
  user,
  lock,
  eye,
  eyeOff,
  arrowRight,
  wifiOff,
  refreshCw,
  helpCircle,
  calendar,
  fileText,
  history,
  receipt,
  users,
  warehouse,
  barChart2,
  download,
  share2,
  minus,
  moreHorizontal,
  arrowUpRight,
  arrowDownLeft,
  layoutGrid,
}

/// Renders crisp Lucide line icons with exact 1.75px logical stroke, round caps, and round joins.
class AppLucideIcon extends StatelessWidget {
  const AppLucideIcon(
    this.glyph, {
    super.key,
    this.size = 20,
    this.color,
    this.strokeWidth = 1.75,
  });

  final LucideGlyph glyph;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ?? IconTheme.of(context).color ?? const Color(0xFF161B26);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LucidePainter(
          glyph: glyph,
          color: resolvedColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _LucidePainter extends CustomPainter {
  const _LucidePainter({
    required this.glyph,
    required this.color,
    required this.strokeWidth,
  });

  final LucideGlyph glyph;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth / scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case LucideGlyph.home:
        final p1 = Path()
          ..moveTo(15, 21)
          ..lineTo(15, 13)
          ..arcToPoint(const Offset(14, 12), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(10, 12)
          ..arcToPoint(const Offset(9, 13), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(9, 21);
        final p2 = Path()
          ..moveTo(3, 10)
          ..arcToPoint(const Offset(3.709, 8.472), radius: const Radius.circular(2))
          ..lineTo(10.709, 2.473)
          ..arcToPoint(const Offset(13.291, 2.473), radius: const Radius.circular(2))
          ..lineTo(20.291, 8.472)
          ..arcToPoint(const Offset(21, 10), radius: const Radius.circular(2))
          ..lineTo(21, 19)
          ..arcToPoint(const Offset(19, 21), radius: const Radius.circular(2))
          ..lineTo(5, 21)
          ..arcToPoint(const Offset(3, 19), radius: const Radius.circular(2))
          ..close();
        canvas.drawPath(p1, paint);
        canvas.drawPath(p2, paint);

      case LucideGlyph.arrowDownToLine:
        canvas.drawLine(const Offset(12, 17), const Offset(12, 3), paint);
        final chev = Path()
          ..moveTo(6, 11)
          ..lineTo(12, 17)
          ..lineTo(18, 11);
        canvas.drawPath(chev, paint);
        canvas.drawLine(const Offset(19, 21), const Offset(5, 21), paint);

      case LucideGlyph.truck:
        final cab = Path()
          ..moveTo(14, 18)
          ..lineTo(14, 6)
          ..arcToPoint(const Offset(12, 4), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(4, 4)
          ..arcToPoint(const Offset(2, 6), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(2, 17)
          ..arcToPoint(const Offset(3, 18), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(5, 18);
        final hood = Path()
          ..moveTo(19, 18)
          ..lineTo(21, 18)
          ..arcToPoint(const Offset(22, 17), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(22, 13.35)
          ..arcToPoint(const Offset(21.78, 12.726), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(18.3, 8.376)
          ..arcToPoint(const Offset(17.52, 8), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(14, 8);
        canvas.drawPath(cab, paint);
        canvas.drawLine(const Offset(15, 18), const Offset(9, 18), paint);
        canvas.drawPath(hood, paint);
        canvas.drawCircle(const Offset(17, 18), 2, paint);
        canvas.drawCircle(const Offset(7, 18), 2, paint);

      case LucideGlyph.boxes:
        final left = Path()
          ..moveTo(2.97, 12.92)
          ..arcToPoint(const Offset(2, 14.63), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(2, 17.87)
          ..arcToPoint(const Offset(2.97, 19.58), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(5.97, 21.38)
          ..arcToPoint(const Offset(8.03, 21.38), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(12, 19)
          ..lineTo(12, 13.5)
          ..lineTo(7, 10.5)
          ..close();
        final right = Path()
          ..moveTo(12, 13.5)
          ..lineTo(12, 19)
          ..lineTo(15.97, 21.38)
          ..arcToPoint(const Offset(18.03, 21.38), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(21.03, 19.58)
          ..arcToPoint(const Offset(22, 17.87), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(22, 14.63)
          ..arcToPoint(const Offset(21.03, 12.92), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(17, 10.5)
          ..close();
        final top = Path()
          ..moveTo(7.97, 4.42)
          ..arcToPoint(const Offset(7, 6.13), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(7, 10.5)
          ..lineTo(12, 13.5)
          ..lineTo(17, 10.5)
          ..lineTo(17, 6.13)
          ..arcToPoint(const Offset(16.03, 4.42), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(13.03, 2.62)
          ..arcToPoint(const Offset(10.97, 2.62), radius: const Radius.circular(2), clockwise: false)
          ..close();
        canvas.drawPath(left, paint);
        canvas.drawLine(const Offset(7, 16.5), const Offset(2.26, 13.65), paint);
        canvas.drawLine(const Offset(7, 16.5), const Offset(12, 13.5), paint);
        canvas.drawLine(const Offset(7, 16.5), const Offset(7, 21.67), paint);
        canvas.drawPath(right, paint);
        canvas.drawLine(const Offset(17, 16.5), const Offset(12, 13.5), paint);
        canvas.drawLine(const Offset(17, 16.5), const Offset(21.74, 13.65), paint);
        canvas.drawLine(const Offset(17, 16.5), const Offset(17, 21.67), paint);
        canvas.drawPath(top, paint);
        canvas.drawLine(const Offset(12, 8), const Offset(7.26, 5.15), paint);
        canvas.drawLine(const Offset(12, 8), const Offset(16.74, 5.15), paint);
        canvas.drawLine(const Offset(12, 13.5), const Offset(12, 8), paint);

      case LucideGlyph.plus:
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), paint);
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), paint);

      case LucideGlyph.x:
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), paint);
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), paint);

      case LucideGlyph.bell:
        final body = Path()
          ..moveTo(6, 8)
          ..arcToPoint(const Offset(18, 8), radius: const Radius.circular(6))
          ..cubicTo(18, 15, 21, 17, 21, 17)
          ..lineTo(3, 17)
          ..cubicTo(3, 17, 6, 15, 6, 8);
        final clapper = Path()
          ..moveTo(10.3, 21)
          ..arcToPoint(const Offset(13.7, 21),
              radius: const Radius.circular(1.94), clockwise: false);
        canvas.drawPath(body, paint);
        canvas.drawPath(clapper, paint);

      case LucideGlyph.search:
        canvas.drawCircle(const Offset(11, 11), 8, paint);
        canvas.drawLine(const Offset(21, 21), const Offset(16.7, 16.7), paint);

      case LucideGlyph.scanLine:
        final tl = Path()
          ..moveTo(3, 7)
          ..lineTo(3, 5)
          ..arcToPoint(const Offset(5, 3), radius: const Radius.circular(2))
          ..lineTo(7, 3);
        final tr = Path()
          ..moveTo(17, 3)
          ..lineTo(19, 3)
          ..arcToPoint(const Offset(21, 5), radius: const Radius.circular(2))
          ..lineTo(21, 7);
        final br = Path()
          ..moveTo(21, 17)
          ..lineTo(21, 19)
          ..arcToPoint(const Offset(19, 21), radius: const Radius.circular(2))
          ..lineTo(17, 21);
        final bl = Path()
          ..moveTo(7, 21)
          ..lineTo(5, 21)
          ..arcToPoint(const Offset(3, 19), radius: const Radius.circular(2))
          ..lineTo(3, 17);
        canvas.drawPath(tl, paint);
        canvas.drawPath(tr, paint);
        canvas.drawPath(br, paint);
        canvas.drawPath(bl, paint);
        canvas.drawLine(const Offset(7, 12), const Offset(17, 12), paint);

      case LucideGlyph.qrCode:
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3, 3, 5, 5), const Radius.circular(1)),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(16, 3, 5, 5), const Radius.circular(1)),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3, 16, 5, 5), const Radius.circular(1)),
          paint,
        );
        final qr1 = Path()
          ..moveTo(21, 16)
          ..lineTo(18, 16)
          ..arcToPoint(const Offset(16, 18), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(16, 21);
        final qr2 = Path()
          ..moveTo(12, 7)
          ..lineTo(12, 10)
          ..arcToPoint(const Offset(10, 12), radius: const Radius.circular(2))
          ..lineTo(7, 12);
        canvas.drawPath(qr1, paint);
        canvas.drawPath(qr2, paint);
        canvas.drawLine(const Offset(21, 21), const Offset(21, 21.01), paint);
        canvas.drawLine(const Offset(3, 12), const Offset(3.01, 12), paint);
        canvas.drawLine(const Offset(12, 3), const Offset(12.01, 3), paint);
        canvas.drawLine(const Offset(12, 16), const Offset(12, 16.01), paint);
        canvas.drawLine(const Offset(16, 12), const Offset(17, 12), paint);
        canvas.drawLine(const Offset(21, 12), const Offset(21, 12.01), paint);
        canvas.drawLine(const Offset(12, 21), const Offset(12, 20), paint);

      case LucideGlyph.package:
        final hex = Path()
          ..moveTo(11, 21.73)
          ..arcToPoint(const Offset(13, 21.73), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(20, 17.73)
          ..arcToPoint(const Offset(21, 16), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(21, 8)
          ..arcToPoint(const Offset(20, 6.27), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(13, 2.27)
          ..arcToPoint(const Offset(11, 2.27), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(4, 6.27)
          ..arcToPoint(const Offset(3, 8), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(3, 16)
          ..arcToPoint(const Offset(4, 17.73), radius: const Radius.circular(2), clockwise: false)
          ..close();
        final topV = Path()
          ..moveTo(3.3, 7)
          ..lineTo(11.003, 11.734)
          ..arcToPoint(const Offset(12.997, 11.734), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(20.7, 7);
        canvas.drawPath(hex, paint);
        canvas.drawLine(const Offset(12, 22), const Offset(12, 12), paint);
        canvas.drawPath(topV, paint);
        canvas.drawLine(const Offset(7.5, 4.27), const Offset(16.5, 9.42), paint);

      case LucideGlyph.packagePlus:
        canvas.drawLine(const Offset(16, 16), const Offset(22, 16), paint);
        canvas.drawLine(const Offset(19, 13), const Offset(19, 19), paint);
        final hex = Path()
          ..moveTo(21, 10)
          ..lineTo(21, 8)
          ..arcToPoint(const Offset(20, 6.27), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(13, 2.27)
          ..arcToPoint(const Offset(11, 2.27), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(4, 6.27)
          ..arcToPoint(const Offset(3, 8), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(3, 16)
          ..arcToPoint(const Offset(4, 17.73), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(11, 21.73)
          ..arcToPoint(const Offset(13, 21.73), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(15, 20.59);
        final mid = Path()
          ..moveTo(3.29, 7)
          ..lineTo(12, 12)
          ..lineTo(20.71, 7);
        canvas.drawPath(hex, paint);
        canvas.drawLine(const Offset(7.5, 4.27), const Offset(16.5, 9.42), paint);
        canvas.drawPath(mid, paint);
        canvas.drawLine(const Offset(12, 22), const Offset(12, 12), paint);

      case LucideGlyph.package2:
        canvas.drawLine(const Offset(12, 22), const Offset(12, 13), paint);
        final lid = Path()
          ..moveTo(15.17, 2.21)
          ..arcToPoint(const Offset(16.8, 2.21), radius: const Radius.circular(1.67))
          ..lineTo(21, 4.57)
          ..arcToPoint(const Offset(21, 7.93), radius: const Radius.circular(1.93))
          ..lineTo(8.82, 14.79)
          ..arcToPoint(const Offset(7.18, 14.79), radius: const Radius.circular(1.655))
          ..lineTo(3, 12.43)
          ..arcToPoint(const Offset(3, 9.07), radius: const Radius.circular(1.93))
          ..close();
        final base = Path()
          ..moveTo(20, 13)
          ..lineTo(20, 16.87)
          ..arcToPoint(const Offset(18.89, 18.7), radius: const Radius.circular(2.06))
          ..lineTo(12.89, 21.78)
          ..arcToPoint(const Offset(11.11, 21.78), radius: const Radius.circular(1.93))
          ..lineTo(5.11, 18.7)
          ..arcToPoint(const Offset(4, 16.87), radius: const Radius.circular(2.06))
          ..lineTo(4, 13);
        final top = Path()
          ..moveTo(21, 12.43)
          ..arcToPoint(const Offset(21, 9.07), radius: const Radius.circular(1.93), clockwise: false)
          ..lineTo(8.83, 2.2)
          ..arcToPoint(const Offset(7.2, 2.2), radius: const Radius.circular(1.64), clockwise: false)
          ..lineTo(3, 4.57)
          ..arcToPoint(const Offset(3, 7.93), radius: const Radius.circular(1.93), clockwise: false)
          ..lineTo(15.18, 14.79)
          ..arcToPoint(const Offset(16.81, 14.79), radius: const Radius.circular(1.636), clockwise: false)
          ..close();
        canvas.drawPath(lid, paint);
        canvas.drawPath(base, paint);
        canvas.drawPath(top, paint);

      case LucideGlyph.shieldCheck:
        final shield = Path()
          ..moveTo(20, 13)
          ..cubicTo(20, 18, 16.5, 20.5, 12.34, 21.95)
          ..arcToPoint(const Offset(11.67, 21.94), radius: const Radius.circular(1))
          ..cubicTo(7.5, 20.5, 4, 18, 4, 13)
          ..lineTo(4, 6)
          ..arcToPoint(const Offset(5, 5), radius: const Radius.circular(1))
          ..cubicTo(7, 5, 9.5, 3.8, 11.24, 2.28)
          ..arcToPoint(const Offset(12.76, 2.28), radius: const Radius.circular(1.17))
          ..cubicTo(14.51, 3.81, 17, 5, 19, 5)
          ..arcToPoint(const Offset(20, 6), radius: const Radius.circular(1))
          ..close();
        final tick = Path()
          ..moveTo(9, 12)
          ..lineTo(11, 14)
          ..lineTo(15, 10);
        canvas.drawPath(shield, paint);
        canvas.drawPath(tick, paint);

      case LucideGlyph.checkCircle2:
        canvas.drawCircle(const Offset(12, 12), 10, paint);
        final tick = Path()
          ..moveTo(9, 12)
          ..lineTo(11, 14)
          ..lineTo(15, 10);
        canvas.drawPath(tick, paint);

      case LucideGlyph.check:
        final tick = Path()
          ..moveTo(20, 6)
          ..lineTo(9, 17)
          ..lineTo(4, 12);
        canvas.drawPath(tick, paint);

      case LucideGlyph.alertTriangle:
        final tri = Path()
          ..moveTo(21.73, 18)
          ..lineTo(13.73, 4)
          ..arcToPoint(const Offset(10.25, 4),
              radius: const Radius.circular(2), clockwise: false)
          ..lineTo(2.25, 18)
          ..arcToPoint(const Offset(4, 21),
              radius: const Radius.circular(2), clockwise: false)
          ..lineTo(20, 21)
          ..arcToPoint(const Offset(21.73, 18),
              radius: const Radius.circular(2), clockwise: false);
        canvas.drawPath(tri, paint);
        canvas.drawLine(const Offset(12, 9), const Offset(12, 13), paint);
        canvas.drawLine(const Offset(12, 17), const Offset(12.01, 17), paint);

      case LucideGlyph.chevronLeft:
        final chevL = Path()
          ..moveTo(15, 18)
          ..lineTo(9, 12)
          ..lineTo(15, 6);
        canvas.drawPath(chevL, paint);

      case LucideGlyph.chevronRight:
        final chev = Path()
          ..moveTo(9, 18)
          ..lineTo(15, 12)
          ..lineTo(9, 6);
        canvas.drawPath(chev, paint);

      case LucideGlyph.zap:
        final bolt = Path()
          ..moveTo(4, 14)
          ..arcToPoint(const Offset(3.22, 12.37), radius: const Radius.circular(1))
          ..lineTo(13.12, 2.17)
          ..arcToPoint(const Offset(13.98, 2.63), radius: const Radius.circular(0.5))
          ..lineTo(12.06, 8.65)
          ..arcToPoint(const Offset(13, 10), radius: const Radius.circular(1), clockwise: false)
          ..lineTo(20, 10)
          ..arcToPoint(const Offset(20.78, 11.63), radius: const Radius.circular(1))
          ..lineTo(10.88, 21.83)
          ..arcToPoint(const Offset(10.02, 21.37), radius: const Radius.circular(0.5))
          ..lineTo(11.94, 15.35)
          ..arcToPoint(const Offset(11, 14), radius: const Radius.circular(1), clockwise: false)
          ..close();
        canvas.drawPath(bolt, paint);

      case LucideGlyph.slidersHorizontal:
        canvas.drawLine(const Offset(21, 4), const Offset(14, 4), paint);
        canvas.drawLine(const Offset(10, 4), const Offset(3, 4), paint);
        canvas.drawLine(const Offset(21, 12), const Offset(12, 12), paint);
        canvas.drawLine(const Offset(8, 12), const Offset(3, 12), paint);
        canvas.drawLine(const Offset(21, 20), const Offset(16, 20), paint);
        canvas.drawLine(const Offset(12, 20), const Offset(3, 20), paint);
        canvas.drawLine(const Offset(14, 2), const Offset(14, 6), paint);
        canvas.drawLine(const Offset(8, 10), const Offset(8, 14), paint);
        canvas.drawLine(const Offset(16, 18), const Offset(16, 22), paint);

      case LucideGlyph.ruler:
        canvas.save();
        canvas.translate(12, 12);
        canvas.rotate(-math.pi / 4);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-10.5, -3.5, 21, 7),
            const Radius.circular(1.8),
          ),
          paint,
        );
        canvas.drawLine(const Offset(-5.5, -3.5), const Offset(-5.5, -0.5), paint);
        canvas.drawLine(const Offset(-2, -3.5), const Offset(-2, -0.5), paint);
        canvas.drawLine(const Offset(1.5, -3.5), const Offset(1.5, -0.5), paint);
        canvas.drawLine(const Offset(5, -3.5), const Offset(5, -0.5), paint);
        canvas.restore();

      case LucideGlyph.user:
        final body = Path()
          ..moveTo(19, 21)
          ..lineTo(19, 19)
          ..arcToPoint(const Offset(15, 15), radius: const Radius.circular(4), clockwise: false)
          ..lineTo(9, 15)
          ..arcToPoint(const Offset(5, 19), radius: const Radius.circular(4), clockwise: false)
          ..lineTo(5, 21);
        canvas.drawPath(body, paint);
        canvas.drawCircle(const Offset(12, 7), 4, paint);

      case LucideGlyph.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 11, 18, 11),
            const Radius.circular(2),
          ),
          paint,
        );
        final shackle = Path()
          ..moveTo(7, 11)
          ..lineTo(7, 7)
          ..arcToPoint(const Offset(17, 7), radius: const Radius.circular(5))
          ..lineTo(17, 11);
        canvas.drawPath(shackle, paint);

      case LucideGlyph.eye:
        final eye = Path()
          ..moveTo(2.062, 12.348)
          ..arcToPoint(const Offset(2.062, 11.652), radius: const Radius.circular(1))
          ..arcToPoint(const Offset(21.938, 11.652), radius: const Radius.circular(10.75))
          ..arcToPoint(const Offset(21.938, 12.348), radius: const Radius.circular(1))
          ..arcToPoint(const Offset(2.062, 12.348), radius: const Radius.circular(10.75))
          ..close();
        canvas.drawPath(eye, paint);
        canvas.drawCircle(const Offset(12, 12), 3, paint);

      case LucideGlyph.eyeOff:
        final top = Path()
          ..moveTo(10.733, 5.076)
          ..arcToPoint(const Offset(21.938, 11.651), radius: const Radius.circular(10.744))
          ..arcToPoint(const Offset(21.938, 12.347), radius: const Radius.circular(1))
          ..arcToPoint(const Offset(20.494, 14.837), radius: const Radius.circular(10.747));
        final pupil = Path()
          ..moveTo(14.084, 14.158)
          ..arcToPoint(const Offset(9.842, 9.916), radius: const Radius.circular(3));
        final bot = Path()
          ..moveTo(17.479, 17.499)
          ..arcToPoint(const Offset(2.062, 12.348), radius: const Radius.circular(10.75))
          ..arcToPoint(const Offset(2.062, 11.652), radius: const Radius.circular(1))
          ..arcToPoint(const Offset(6.508, 6.509), radius: const Radius.circular(10.75));
        canvas.drawPath(top, paint);
        canvas.drawPath(pupil, paint);
        canvas.drawPath(bot, paint);
        canvas.drawLine(const Offset(2, 2), const Offset(22, 22), paint);

      case LucideGlyph.arrowRight:
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), paint);
        final head = Path()
          ..moveTo(12, 5)
          ..lineTo(19, 12)
          ..lineTo(12, 19);
        canvas.drawPath(head, paint);

      case LucideGlyph.wifiOff:
        canvas.drawLine(const Offset(12, 20), const Offset(12.01, 20), paint);
        final a1 = Path()
          ..moveTo(8.5, 16.429)
          ..arcToPoint(const Offset(15.5, 16.429), radius: const Radius.circular(5));
        final a2 = Path()
          ..moveTo(5, 12.859)
          ..arcToPoint(const Offset(10.17, 10.169), radius: const Radius.circular(10));
        final a2r = Path()
          ..moveTo(19, 12.859)
          ..arcToPoint(const Offset(16.993, 11.336),
              radius: const Radius.circular(10), clockwise: false);
        final a3 = Path()
          ..moveTo(2, 8.82)
          ..arcToPoint(const Offset(6.177, 6.177), radius: const Radius.circular(15));
        final a3r = Path()
          ..moveTo(22, 8.82)
          ..arcToPoint(const Offset(10.712, 5.056),
              radius: const Radius.circular(15), clockwise: false);
        canvas.drawPath(a1, paint);
        canvas.drawPath(a2, paint);
        canvas.drawPath(a2r, paint);
        canvas.drawPath(a3, paint);
        canvas.drawPath(a3r, paint);
        canvas.drawLine(const Offset(2, 2), const Offset(22, 22), paint);

      case LucideGlyph.refreshCw:
        canvas.drawArc(
          const Rect.fromLTWH(3, 3, 18, 18),
          0,
          1.75 * math.pi,
          false,
          paint,
        );
        final arrow = Path()
          ..moveTo(21, 3)
          ..lineTo(21, 8)
          ..lineTo(16, 8);
        canvas.drawPath(arrow, paint);

      case LucideGlyph.helpCircle:
        canvas.drawCircle(const Offset(12, 12), 10, paint);
        final q = Path()
          ..moveTo(9.09, 9)
          ..arcToPoint(const Offset(14.92, 10), radius: const Radius.circular(3))
          ..cubicTo(14.92, 12, 12, 13, 12, 13);
        canvas.drawPath(q, paint);
        canvas.drawLine(const Offset(12, 17), const Offset(12.01, 17), paint);

      case LucideGlyph.calendar:
        canvas.drawLine(const Offset(8, 2), const Offset(8, 6), paint);
        canvas.drawLine(const Offset(16, 2), const Offset(16, 6), paint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 4, 18, 18),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.drawLine(const Offset(3, 10), const Offset(21, 10), paint);

      case LucideGlyph.fileText:
        final doc = Path()
          ..moveTo(14, 2)
          ..lineTo(6, 2)
          ..arcToPoint(const Offset(4, 4), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(4, 20)
          ..arcToPoint(const Offset(6, 22), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(18, 22)
          ..arcToPoint(const Offset(20, 20), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(20, 8)
          ..close();
        canvas.drawPath(doc, paint);
        canvas.drawPath(
          Path()
            ..moveTo(14, 2)
            ..lineTo(14, 8)
            ..lineTo(20, 8),
          paint,
        );
        canvas.drawLine(const Offset(8, 13), const Offset(16, 13), paint);
        canvas.drawLine(const Offset(8, 17), const Offset(16, 17), paint);

      case LucideGlyph.history:
        canvas.drawArc(
          const Rect.fromLTWH(3, 3, 18, 18),
          -math.pi * 0.75,
          1.6 * math.pi,
          false,
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 3)
            ..lineTo(3, 8)
            ..lineTo(8, 8),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 7)
            ..lineTo(12, 12)
            ..lineTo(16, 14),
          paint,
        );

      case LucideGlyph.receipt:
        canvas.drawPath(
          Path()
            ..moveTo(4, 2)
            ..lineTo(20, 2)
            ..lineTo(20, 22)
            ..lineTo(17, 20)
            ..lineTo(14, 22)
            ..lineTo(12, 20)
            ..lineTo(10, 22)
            ..lineTo(7, 20)
            ..lineTo(4, 22)
            ..close(),
          paint,
        );
        canvas.drawLine(const Offset(8, 8), const Offset(16, 8), paint);
        canvas.drawLine(const Offset(8, 12), const Offset(16, 12), paint);
        canvas.drawLine(const Offset(8, 16), const Offset(13, 16), paint);

      case LucideGlyph.users:
        canvas.drawCircle(const Offset(9, 7), 4, paint);
        canvas.drawArc(
          const Rect.fromLTWH(2, 15, 14, 12),
          math.pi,
          math.pi,
          false,
          paint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(13, 3.2, 5, 7.6),
          -math.pi * 0.35,
          math.pi * 0.7,
          false,
          paint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(16, 15.3, 6, 10),
          math.pi * 1.15,
          math.pi * 0.5,
          false,
          paint,
        );

      case LucideGlyph.warehouse:
        canvas.drawPath(
          Path()
            ..moveTo(22, 8.35)
            ..lineTo(22, 20)
            ..arcToPoint(const Offset(20, 22), radius: const Radius.circular(2))
            ..lineTo(4, 22)
            ..arcToPoint(const Offset(2, 20), radius: const Radius.circular(2))
            ..lineTo(2, 8.35)
            ..lineTo(12, 3)
            ..close(),
          paint,
        );
        canvas.drawLine(const Offset(6, 18), const Offset(18, 18), paint);
        canvas.drawLine(const Offset(6, 14), const Offset(18, 14), paint);
        canvas.drawRect(const Rect.fromLTWH(6, 10, 12, 12), paint);

      case LucideGlyph.barChart2:
        canvas.drawLine(const Offset(18, 20), const Offset(18, 10), paint);
        canvas.drawLine(const Offset(12, 20), const Offset(12, 4), paint);
        canvas.drawLine(const Offset(6, 20), const Offset(6, 14), paint);

      case LucideGlyph.download:
        canvas.drawPath(
          Path()
            ..moveTo(21, 15)
            ..lineTo(21, 19)
            ..arcToPoint(const Offset(19, 21), radius: const Radius.circular(2))
            ..lineTo(5, 21)
            ..arcToPoint(const Offset(3, 19), radius: const Radius.circular(2))
            ..lineTo(3, 15),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 10)
            ..lineTo(12, 15)
            ..lineTo(17, 10),
          paint,
        );
        canvas.drawLine(const Offset(12, 15), const Offset(12, 3), paint);

      case LucideGlyph.share2:
        canvas.drawCircle(const Offset(18, 5), 3, paint);
        canvas.drawCircle(const Offset(6, 12), 3, paint);
        canvas.drawCircle(const Offset(18, 19), 3, paint);
        canvas.drawLine(const Offset(8.59, 13.51), const Offset(15.42, 17.49), paint);
        canvas.drawLine(const Offset(15.41, 6.51), const Offset(8.59, 10.49), paint);

      case LucideGlyph.minus:
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), paint);

      case LucideGlyph.moreHorizontal:
        final dotPaint = Paint()
          ..color = color
          ..style = PaintingStyle.fill;
        canvas.drawCircle(const Offset(6, 12), 1.6, dotPaint);
        canvas.drawCircle(const Offset(12, 12), 1.6, dotPaint);
        canvas.drawCircle(const Offset(18, 12), 1.6, dotPaint);

      case LucideGlyph.arrowUpRight:
        canvas.drawLine(const Offset(7, 17), const Offset(17, 7), paint);
        canvas.drawPath(
          Path()
            ..moveTo(8, 7)
            ..lineTo(17, 7)
            ..lineTo(17, 16),
          paint,
        );

      case LucideGlyph.arrowDownLeft:
        canvas.drawLine(const Offset(17, 7), const Offset(7, 17), paint);
        canvas.drawPath(
          Path()
            ..moveTo(16, 17)
            ..lineTo(7, 17)
            ..lineTo(7, 8),
          paint,
        );

      case LucideGlyph.layoutGrid:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 3, 7, 7),
            const Radius.circular(1.5),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14, 3, 7, 7),
            const Radius.circular(1.5),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14, 14, 7, 7),
            const Radius.circular(1.5),
          ),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 14, 7, 7),
            const Radius.circular(1.5),
          ),
          paint,
        );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LucidePainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
