import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SettingsService.parseThemeMode', () {
    test('reads light and system', () {
      expect(SettingsService.parseThemeMode('light'), ThemeMode.light);
      expect(SettingsService.parseThemeMode('system'), ThemeMode.system);
    });

    test('falls back to system for the removed dark option and junk', () {
      expect(SettingsService.parseThemeMode('dark'), ThemeMode.system);
      expect(SettingsService.parseThemeMode(null), ThemeMode.system);
      expect(SettingsService.parseThemeMode('banana'), ThemeMode.system);
    });
  });

  group('SettingsService storage', () {
    test('nothing stored means system', () async {
      expect(await SettingsService().loadThemeMode(), ThemeMode.system);
    });

    test('a saved mode is loaded again', () async {
      final SettingsService service = SettingsService();
      await service.saveThemeMode(ThemeMode.light);

      expect(await SettingsService().loadThemeMode(), ThemeMode.light);
    });

    test('an invalid stored value loads as system', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'theme_mode': 'banana',
      });

      expect(await SettingsService().loadThemeMode(), ThemeMode.system);
    });

    test('a legacy dark value loads as system', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'theme_mode': 'dark',
      });

      expect(await SettingsService().loadThemeMode(), ThemeMode.system);
    });
  });
}
