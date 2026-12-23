import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Circular progress with a large Fraunces value centred inside the ring.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    required this.centerText,
    this.size = 96,
    this.color,
  });

  final double progress;
  final String centerText;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final double target = progress.clamp(0.0, 1.0).toDouble();
    final bool complete = target >= 1.0;
    final Color ringColor = complete
        ? tokens.success
        : (color ?? tokens.primary);
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);
    final TextStyle? valueStyle = Theme.of(context).textTheme.headlineMedium
        ?.copyWith(
          fontSize: size * 0.26,
          height: 1,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          color: complete ? tokens.success : tokens.ink,
        );

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  progress: value,
                  color: ringColor,
                  trackColor: tokens.surfaceMuted,
                ),
              ),
              // The padding keeps at least 12 px of clear space inside the
              // ring while FittedBox stops long values from touching it.
              Padding(
                padding: EdgeInsets.all(size * 0.23),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    centerText,
                    maxLines: 1,
                    style: AppTheme.tabular(valueStyle ?? const TextStyle()),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  static const double _stroke = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - _stroke) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) {
      return;
    }

    final Paint barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, barPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
