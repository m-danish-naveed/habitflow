import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_tokens.dart';

/// The HabitFlow mark: an open ring with a dot at the end of the arc.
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
    final double stroke = size * 0.14;
    final Offset center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    final double radius = (size - stroke) / 2;
    final Rect ring = Rect.fromCircle(center: center, radius: radius);

    final Paint ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // Start a little above the right edge and stop short of it, leaving the
    // same top-right opening as the launcher icon.
    final double start = -0.35;
    final double sweep = math.pi * 5 / 3;
    canvas.drawArc(ring, start, sweep, false, ringPaint);

    final double end = start + sweep;
    final Offset dot = center +
        Offset(math.cos(end) * radius, math.sin(end) * radius);
    canvas.drawCircle(dot, stroke * 0.62, Paint()..color = color);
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
