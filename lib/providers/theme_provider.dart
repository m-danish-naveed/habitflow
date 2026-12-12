import 'package:flutter/material.dart';

import '../services/settings_service.dart';

/// Holds the chosen theme mode and persists it.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._service, ThemeMode initial) : _mode = initial;

  final SettingsService _service;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  Future<void> setMode(ThemeMode newMode) async {
    if (newMode == _mode) {
      return;
    }

    _mode = newMode;
    // Notify first so the whole app repaints instantly; saving is only
    // persistence and must not delay the visible change.
    notifyListeners();

    await _service.saveThemeMode(newMode);
  }
}
