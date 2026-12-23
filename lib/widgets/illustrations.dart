import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Editorial line-art illustrations drawn from the palette only.
///
/// 0 = concentric habit loop, 1 = rising sun on a horizon, 2 = three
/// overlapping circles for friends.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    super.key,
    required this.variant,
    this.size = 180,
  });

  final int variant;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OnboardingPainter(
          variant: variant,
          primary: tokens.primary,
          surfaceMuted: tokens.surfaceMuted,
          ink: tokens.ink,
        ),
      ),
    );
  }
}

/// Small sun-on-horizon drawing for quiet empty states.
class HorizonIllustration extends StatelessWidget {
  const HorizonIllustration({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OnboardingPainter(
          variant: 1,
          primary: tokens.primary,
          surfaceMuted: tokens.surfaceMuted,
          ink: tokens.ink,
        ),
      ),
    );
  }
}

class _OnboardingPainter extends CustomPainter {
  const _OnboardingPainter({
    required this.variant,
    required this.primary,
    required this.surfaceMuted,
    required this.ink,
  });

  final int variant;
  final Color primary;
  final Color surfaceMuted;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = math.min(size.width, size.height);
    final Offset center = Offset(size.width / 2, size.height / 2);

    switch (variant) {
      case 0:
        _paintRings(canvas, center, s);
      case 1:
        _paintSun(canvas, center, s);
      default:
        _paintFriends(canvas, center, s);
    }
  }

  void _paintRings(Canvas canvas, Offset center, double s) {
    final double radius = s * 0.36;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = surfaceMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.55,
      false,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(
      center,
      s * 0.20,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.018,
    );

    canvas.drawCircle(center, s * 0.065, Paint()..color = primary);
  }

  void _paintSun(Canvas canvas, Offset center, double s) {
    final double horizonY = center.dy + s * 0.15;
    final Offset sunCenter = Offset(center.dx, horizonY);

    // Faint arcs above the sun.
    final Paint arcPaint = Paint()
      ..color = surfaceMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03
      ..strokeCap = StrokeCap.round;
    for (final double factor in <double>[0.74, 0.92]) {
      final double arcRadius = s * factor * 0.5;
      canvas.drawArc(
        Rect.fromCircle(center: sunCenter, radius: arcRadius),
        math.pi,
        math.pi,
        false,
        arcPaint,
      );
    }

    // Rising half sun, clipped at the horizon line.
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, s, horizonY));
    canvas.drawCircle(sunCenter, s * 0.27, Paint()..color = primary);
    canvas.restore();

    // Horizon and a quiet ground line.
    final Paint linePaint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.016
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(s * 0.12, horizonY),
      Offset(s * 0.88, horizonY),
      linePaint,
    );
    canvas.drawLine(
      Offset(s * 0.24, horizonY + s * 0.10),
      Offset(s * 0.76, horizonY + s * 0.10),
      Paint()
        ..color = surfaceMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.03
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintFriends(Canvas canvas, Offset center, double s) {
    final double radius = s * 0.21;
    final List<Offset> centers = <Offset>[
      center + Offset(-s * 0.12, -s * 0.08),
      center + Offset(s * 0.12, -s * 0.08),
      center + Offset(0, s * 0.13),
    ];

    // A soft paper disc anchors the three rings.
    canvas.drawCircle(center, s * 0.36, Paint()..color = surfaceMuted);

    final Paint ringPaint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.016;
    for (final Offset c in centers) {
      canvas.drawCircle(c, radius, ringPaint);
    }

    // Shared centre: the small consistent habit everyone returns to.
    canvas.drawCircle(center, s * 0.055, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(covariant _OnboardingPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.primary != primary ||
        oldDelegate.surfaceMuted != surfaceMuted ||
        oldDelegate.ink != ink;
  }
}
