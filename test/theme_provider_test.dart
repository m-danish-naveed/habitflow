import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/theme_provider.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('setMode changes the mode and notifies once', () async {
    final ThemeProvider provider = ThemeProvider(
      SettingsService(),
      ThemeMode.system,
    );
    int notifications = 0;
    provider.addListener(() => notifications += 1);

    await provider.setMode(ThemeMode.light);

    expect(provider.mode, ThemeMode.light);
    expect(notifications, 1);
  });

  test('setting the same mode does not notify', () async {
    final ThemeProvider provider = ThemeProvider(
      SettingsService(),
      ThemeMode.light,
    );
    int notifications = 0;
    provider.addListener(() => notifications += 1);

    await provider.setMode(ThemeMode.light);

    expect(provider.mode, ThemeMode.light);
    expect(notifications, 0);
  });

  test('the new mode is persisted', () async {
    final ThemeProvider provider = ThemeProvider(
      SettingsService(),
      ThemeMode.system,
    );

    await provider.setMode(ThemeMode.light);

    expect(await SettingsService().loadThemeMode(), ThemeMode.light);
  });
}
