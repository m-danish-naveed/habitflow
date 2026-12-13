import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The design tokens every screen reads through `context.tokens`.
///
/// They live in a ThemeExtension so light/dark values animate with the theme
/// and widget tests that use a plain ThemeData still get a safe fallback.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.success,
    required this.warning,
    required this.error,
    required this.streak,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color inkFaint;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color success;
  final Color warning;
  final Color error;
  final Color streak;

  static const AppTokens light = AppTokens(
    background: LightPalette.background,
    surface: LightPalette.surface,
    surfaceMuted: LightPalette.surfaceMuted,
    border: LightPalette.border,
    ink: LightPalette.ink,
    inkMuted: LightPalette.inkMuted,
    inkFaint: LightPalette.inkFaint,
    primary: LightPalette.primary,
    onPrimary: LightPalette.onPrimary,
    primarySoft: LightPalette.primarySoft,
    onPrimarySoft: LightPalette.onPrimarySoft,
    success: LightPalette.success,
    warning: LightPalette.warning,
    error: LightPalette.error,
    streak: LightPalette.streak,
  );

  static const AppTokens dark = AppTokens(
    background: DarkPalette.background,
    surface: DarkPalette.surface,
    surfaceMuted: DarkPalette.surfaceMuted,
    border: DarkPalette.border,
    ink: DarkPalette.ink,
    inkMuted: DarkPalette.inkMuted,
    inkFaint: DarkPalette.inkFaint,
    primary: DarkPalette.primary,
    onPrimary: DarkPalette.onPrimary,
    primarySoft: DarkPalette.primarySoft,
    onPrimarySoft: DarkPalette.onPrimarySoft,
    success: DarkPalette.success,
    warning: DarkPalette.warning,
    error: DarkPalette.error,
    streak: DarkPalette.streak,
  );

  @override
  AppTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? inkFaint,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? success,
    Color? warning,
    Color? error,
    Color? streak,
  }) {
    return AppTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkFaint: inkFaint ?? this.inkFaint,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      streak: streak ?? this.streak,
    );
  }

  @override
  AppTokens lerp(covariant AppTokens? other, double t) {
    if (other == null) {
      return this;
    }
    return AppTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimarySoft: Color.lerp(onPrimarySoft, other.onPrimarySoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      streak: Color.lerp(streak, other.streak, t)!,
    );
  }
}

/// Reads the design tokens with a light/dark fallback for plain themes.
extension AppTokensX on BuildContext {
  AppTokens get tokens =>
      Theme.of(this).extension<AppTokens>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppTokens.dark
          : AppTokens.light);
}
