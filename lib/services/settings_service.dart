import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The only place that touches SharedPreferences for app settings.
class SettingsService {
  static const String _themeKey = 'theme_mode';

  /// Public so it can be tested without touching storage.
  static ThemeMode parseThemeMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        // null, 'system' and anything unknown all mean "follow the phone".
        return ThemeMode.system;
    }
  }

  Future<ThemeMode> loadThemeMode() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return parseThemeMode(prefs.getString(_themeKey));
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, mode.name);
    } catch (_) {
      // Storage errors are swallowed on purpose: the theme still changes for
      // this session, and the next launch just falls back to the last saved
      // choice instead of crashing.
    }
  }
}
