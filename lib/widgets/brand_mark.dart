import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_tokens.dart';

/// The HabitFlow mark: an open habit loop crossed by a check mark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          color: color ?? context.tokens.primary,
          size: size,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    // Geometry is shared with the launcher icon on a 108-unit grid, so the
    // in-app mark and the home-screen icon stay identical.
    final double unit = math.min(canvasSize.width, canvasSize.height) / 108;
    final Offset center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    final double radius = 25.5 * unit;

    final Paint strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.4 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Open ring with the gap at the top-right.
    final Rect ring = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      ring,
      -12 * math.pi / 180,
      294 * math.pi / 180,
      false,
      strokePaint,
    );

    // Check mark whose long arm breaks through the ring's gap.
    Offset point(double x, double y) =>
        center + Offset((x - 54) * unit, (y - 54) * unit);
    final Offset checkStart = point(38.5, 55);
    final Offset checkElbow = point(48.5, 65.5);
    final Offset checkTip = point(72, 37.5);
    final Path check = Path()
      ..moveTo(checkStart.dx, checkStart.dy)
      ..lineTo(checkElbow.dx, checkElbow.dy)
      ..lineTo(checkTip.dx, checkTip.dy);
    canvas.drawPath(check, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.size != size;
  }
}

/// Mark plus the lowercase habitflow wordmark, read as one label.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;

    return Semantics(
      label: 'HabitFlow',
      container: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BrandMark(size: size, color: tokens.primary),
          SizedBox(width: size * 0.28),
          Text(
            'habitflow',
            style: GoogleFonts.fraunces(
              fontSize: size,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
              color: tokens.ink,
            ),
          ),
        ],
      ),
    );
  }
}
