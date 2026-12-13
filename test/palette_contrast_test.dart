import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/theme/app_colors.dart';
import 'package:habitflow/utils/contrast.dart';

/// Asserts one theme's text and UI colours against the WCAG thresholds.
void checkPalette({
  required String name,
  required Color background,
  required Color surface,
  required Color surfaceMuted,
  required Color ink,
  required Color inkMuted,
  required Color primary,
  required Color onPrimary,
  required Color primarySoft,
  required Color onPrimarySoft,
  required Color success,
  required Color warning,
  required Color error,
  required Color streak,
}) {
  void atLeast(Color a, Color b, double threshold, String label) {
    final double ratio = contrastRatio(a.toARGB32(), b.toARGB32());
    expect(
      ratio,
      greaterThanOrEqualTo(threshold),
      reason: '$name: $label should be at least $threshold:1 (was '
          '${ratio.toStringAsFixed(2)})',
    );
  }

  for (final MapEntry<String, Color> bg
      in <String, Color>{
        'background': background,
        'surface': surface,
        'surfaceMuted': surfaceMuted,
      }.entries) {
    atLeast(ink, bg.value, 7.0, 'ink on ${bg.key}');
    atLeast(inkMuted, bg.value, 4.5, 'inkMuted on ${bg.key}');
  }

  atLeast(onPrimary, primary, 4.5, 'onPrimary on primary');
  atLeast(onPrimarySoft, primarySoft, 4.5, 'onPrimarySoft on primarySoft');
  atLeast(primary, background, 3.0, 'primary on background');
  atLeast(primary, surface, 3.0, 'primary on surface');

  for (final MapEntry<String, Color> bg
      in <String, Color>{
        'background': background,
        'surface': surface,
      }.entries) {
    atLeast(success, bg.value, 3.0, 'success on ${bg.key}');
    atLeast(warning, bg.value, 3.0, 'warning on ${bg.key}');
    atLeast(error, bg.value, 3.0, 'error on ${bg.key}');
    atLeast(streak, bg.value, 3.0, 'streak on ${bg.key}');
  }
}

void main() {
  test('light palette contrast', () {
    checkPalette(
      name: 'light',
      background: LightPalette.background,
      surface: LightPalette.surface,
      surfaceMuted: LightPalette.surfaceMuted,
      ink: LightPalette.ink,
      inkMuted: LightPalette.inkMuted,
      primary: LightPalette.primary,
      onPrimary: LightPalette.onPrimary,
      primarySoft: LightPalette.primarySoft,
      onPrimarySoft: LightPalette.onPrimarySoft,
      success: LightPalette.success,
      warning: LightPalette.warning,
      error: LightPalette.error,
      streak: LightPalette.streak,
    );
  });

  test('dark palette contrast', () {
    checkPalette(
      name: 'dark',
      background: DarkPalette.background,
      surface: DarkPalette.surface,
      surfaceMuted: DarkPalette.surfaceMuted,
      ink: DarkPalette.ink,
      inkMuted: DarkPalette.inkMuted,
      primary: DarkPalette.primary,
      onPrimary: DarkPalette.onPrimary,
      primarySoft: DarkPalette.primarySoft,
      onPrimarySoft: DarkPalette.onPrimarySoft,
      success: DarkPalette.success,
      warning: DarkPalette.warning,
      error: DarkPalette.error,
      streak: DarkPalette.streak,
    );
  });

  test('category colours work on every background and surface', () {
    final List<Color> categories = <Color>[
      LightPalette.study,
      LightPalette.health,
      LightPalette.fitness,
      LightPalette.personal,
    ];
    final Map<String, Color> grounds = <String, Color>{
      'light background': LightPalette.background,
      'light surface': LightPalette.surface,
      'dark background': DarkPalette.background,
      'dark surface': DarkPalette.surface,
    };

    for (final Color category in categories) {
      for (final MapEntry<String, Color> ground in grounds.entries) {
        final double ratio = contrastRatio(
          category.toARGB32(),
          ground.value.toARGB32(),
        );
        expect(
          ratio,
          greaterThanOrEqualTo(3.0),
          reason: 'category ${category.toARGB32().toRadixString(16)} on '
              '${ground.key} should be at least 3:1 '
              '(was ${ratio.toStringAsFixed(2)})',
        );
      }
    }
  });

  test('avatar colours are readable with a white initial', () {
    for (final Color color in AvatarPalette.colors) {
      final double ratio = contrastRatio(
        color.toARGB32(),
        const Color(0xFFFFFFFF).toARGB32(),
      );
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: 'avatar colour ${color.toARGB32().toRadixString(16)} needs '
            '4.5:1 against white (was ${ratio.toStringAsFixed(2)})',
      );
    }
  });
}
