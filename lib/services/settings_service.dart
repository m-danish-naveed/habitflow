import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/lock_timeout.dart';

/// The only place that touches SharedPreferences for app settings.
class SettingsService {
  static const String _themeKey = 'theme_mode';
  static const String _appLockEnabledKey = 'app_lock_enabled';
  static const String _appLockTimeoutKey = 'app_lock_timeout';

  /// Public so it can be tested without touching storage.
  static ThemeMode parseThemeMode(String? value) {
    if (value == 'light') {
      return ThemeMode.light;
    }
    // 'system', a legacy 'dark' value (that option was removed) and anything
    // unknown all mean "follow the phone".
    return ThemeMode.system;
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

  /// A storage error disables the lock rather than blocking the app.
  Future<bool> loadAppLockEnabled() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_appLockEnabledKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// The caller needs to know whether saving worked.
  Future<bool> saveAppLockEnabled(bool value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_appLockEnabledKey, value);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<LockTimeout> loadLockTimeout() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return parseLockTimeout(prefs.getString(_appLockTimeoutKey));
    } catch (_) {
      return LockTimeout.oneMinute;
    }
  }

  Future<bool> saveLockTimeout(LockTimeout value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_appLockTimeoutKey, value.storageValue);
      return true;
    } catch (_) {
      return false;
    }
  }
}
