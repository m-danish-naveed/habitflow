/// WCAG 2.x contrast maths, kept pure so it can be unit tested.
library;

import 'dart:math' as math;

/// Relative luminance of a 32-bit ARGB colour.
double relativeLuminance(int argb) {
  final int r = (argb >> 16) & 0xFF;
  final int g = (argb >> 8) & 0xFF;
  final int b = argb & 0xFF;

  double linearise(int channel) {
    final double c = channel / 255.0;
    return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearise(r) +
      0.7152 * linearise(g) +
      0.0722 * linearise(b);
}

/// Contrast ratio between two colours, from 1.0 to 21.0.
/// The order of the arguments does not matter.
double contrastRatio(int a, int b) {
  final double la = relativeLuminance(a);
  final double lb = relativeLuminance(b);
  final double lighter = math.max(la, lb);
  final double darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}
