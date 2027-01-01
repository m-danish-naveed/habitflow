import 'package:flutter/material.dart';

/// Exact palette values from DESIGN.md.
///
/// Adjust a hex only if test/palette_contrast_test.dart fails, and only by the
/// smallest amount that makes it pass.

/// Warm paper palette used in light mode.
abstract final class LightPalette {
  static const Color background = Color(0xFFF7F3EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFE9DE);
  static const Color border = Color(0xFFE3DBCB);
  static const Color ink = Color(0xFF1C2823);
  static const Color inkMuted = Color(0xFF5B6760);
  static const Color inkFaint = Color(0xFF8E9892);
  static const Color primary = Color(0xFFC4472B);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primarySoft = Color(0xFFF6E2DA);
  static const Color onPrimarySoft = Color(0xFF8F2F1A);
  static const Color success = Color(0xFF2F8F5B);
  static const Color warning = Color(0xFFB7791F);
  static const Color error = Color(0xFFB3261E);
  static const Color streak = Color(0xFFD2661A);

  // Category colours are one set shared by both themes.
  static const Color study = Color(0xFF4A78C4);
  static const Color health = Color(0xFF2F9E6E);
  static const Color fitness = Color(0xFFC9791A);
  static const Color personal = Color(0xFF8E5BB0);
}

/// Warm charcoal palette used in dark mode.
abstract final class DarkPalette {
  static const Color background = Color(0xFF151311);
  static const Color surface = Color(0xFF1F1C19);
  static const Color surfaceMuted = Color(0xFF2A2622);
  static const Color border = Color(0xFF37322C);
  static const Color ink = Color(0xFFF3EEE6);
  static const Color inkMuted = Color(0xFFB7AFA3);
  static const Color inkFaint = Color(0xFF7C746A);
  static const Color primary = Color(0xFFE0684B);
  static const Color onPrimary = Color(0xFF1A0C07);
  static const Color primarySoft = Color(0xFF3A231C);
  static const Color onPrimarySoft = Color(0xFFF2B5A5);
  static const Color success = Color(0xFF4CB87D);
  static const Color warning = Color(0xFFE0A23C);
  static const Color error = Color(0xFFF2766D);
  static const Color streak = Color(0xFFF08A3A);

  static const Color study = Color(0xFF4A78C4);
  static const Color health = Color(0xFF2F9E6E);
  static const Color fitness = Color(0xFFC9791A);
  static const Color personal = Color(0xFF8E5BB0);
}

/// Muted earthy colours for user avatars. Each one reaches at least 4.5:1
/// against white, so the white initial stays readable.
abstract final class AvatarPalette {
  static const List<Color> colors = <Color>[
    Color(0xFF7A5C3E),
    Color(0xFF4F6D5A),
    Color(0xFF4A5F8A),
    Color(0xFF8A4B6B),
    Color(0xFF5E6B3A),
    Color(0xFF8C4A3A),
  ];
}

/// Backwards-compatible colour access for existing screens.
///
/// New code should read [AppTokens] through `context.tokens`; these constants
/// stay only so the rest of the app keeps compiling during the design refresh.
class AppColors {
  const AppColors._();

  static const Color primary = LightPalette.primary;

  /// Kept for compatibility: the new system uses one accent (primary).
  static const Color secondary = LightPalette.streak;

  static const Color success = LightPalette.success;
  static const Color warning = LightPalette.warning;
  static const Color error = LightPalette.error;
  static const Color streak = LightPalette.streak;

  static const Color study = LightPalette.study;
  static const Color health = LightPalette.health;
  static const Color fitness = LightPalette.fitness;
  static const Color personal = LightPalette.personal;

  static const Color lightBackground = LightPalette.background;
  static const Color lightSurface = LightPalette.surface;
  static const Color darkBackground = DarkPalette.background;
  static const Color darkSurface = DarkPalette.surface;

  /// Returns the colour for a habit category name.
  /// Unknown categories fall back to the brand colour.
  static Color categoryColor(String category) => switch (category) {
    'Study' => study,
    'Health' => health,
    'Fitness' => fitness,
    'Personal' => personal,
    _ => primary,
  };
}
