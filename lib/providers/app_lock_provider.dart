// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../services/app_lock_service.dart';
import '../services/settings_service.dart';
import '../utils/lock_timeout.dart';

/// Result of a settings change, with an optional message for the UI.
class LockChangeResult {
  const LockChangeResult(this.changed, [this.message]);

  final bool changed;
  final String? message;
}

/// Owns the lock state and the authentication flow.
class AppLockProvider extends ChangeNotifier {
  AppLockProvider(
    this._service,
    this._settings, {
    required bool enabled,
    required LockTimeout timeout,
    required bool startLocked,
    DateTime Function()? clock,
    Duration cooldown = const Duration(milliseconds: 1500),
  }) : _enabled = enabled,
       _timeout = timeout,
       _locked = startLocked,
       _clock = clock ?? DateTime.now,
       _cooldown = cooldown;

  final AppLockService _service;
  final SettingsService _settings;
  final DateTime Function() _clock;
  final Duration _cooldown;

  bool _disposed = false;
  bool _enabled;
  LockTimeout _timeout;
  bool _locked;
  bool _isAuthenticating = false;
  String? _message;
  DateTime? _backgroundedAt;
  DateTime? _lastAuthEnd;
  String? _notice;

  bool get enabled => _enabled;
  LockTimeout get timeout => _timeout;
  bool get locked => _locked;
  bool get isAuthenticating => _isAuthenticating;
  String? get message => _message;

  /// One-shot message for the next SnackBar (for example the auto-disable).
  String? takeNotice() {
    final String? notice = _notice;
    _notice = null;
    return notice;
  }

  Future<void> unlock() async {
    if (!_locked || _isAuthenticating) {
      return;
    }

    _isAuthenticating = true;
    _message = null;
    notifyListeners();

    try {
      final AuthOutcome outcome = await _service.authenticate(
        'Unlock HabitFlow',
      );
      if (_disposed) {
        return;
      }

      switch (outcome) {
        case AuthOutcome.success:
          _locked = false;
        case AuthOutcome.cancelled:
          // The user cancelled: stay locked without an error.
          break;
        case AuthOutcome.lockedOut:
          _message =
              'Too many attempts. Try again later or use your phone PIN.';
        case AuthOutcome.failed:
          _message = 'Could not verify you. Please try again.';
        case AuthOutcome.notSetUp:
          // Never lock the user out: disable the lock for good.
          await _settings.saveAppLockEnabled(false);
          if (_disposed) {
            return;
          }
          _enabled = false;
          _locked = false;
          _notice =
              'App lock was turned off because your phone has no screen lock.';
      }
    } finally {
      _isAuthenticating = false;
      _lastAuthEnd = _clock();
      notifyListeners();
    }
  }

  void onBackgrounded() {
    // Events during the system prompt are ignored because the PIN screen
    // briefly sends the app to the background.
    if (!_enabled || _locked || _isAuthenticating) {
      return;
    }
    _backgroundedAt ??= _clock();
  }

  /// True when the screen should start an unlock prompt now.
  bool onResumed({required bool signedIn}) {
    if (!_enabled || !signedIn) {
      _backgroundedAt = null;
      return false;
    }
    if (_isAuthenticating) {
      return false;
    }

    final DateTime? lastAuthEnd = _lastAuthEnd;
    if (lastAuthEnd != null &&
        _clock().difference(lastAuthEnd) < _cooldown) {
      // Stops a cancelled prompt from reopening itself immediately.
      return false;
    }

    if (_locked) {
      return true;
    }

    final bool lock = AppLockPolicy.shouldLock(
      backgroundedAt: _backgroundedAt,
      now: _clock(),
      timeout: _timeout.duration,
    );
    _backgroundedAt = null;

    if (lock) {
      _locked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<LockChangeResult> setEnabled(bool value) async {
    if (_isAuthenticating) {
      return const LockChangeResult(false);
    }

    _isAuthenticating = true;
    notifyListeners();

    try {
      if (value) {
        if (!await _service.isSupported()) {
          return const LockChangeResult(
            false,
            'This phone does not support fingerprint, face or PIN unlock.',
          );
        }

        final AuthOutcome outcome = await _service.authenticate(
          'Confirm to turn on App lock',
        );
        switch (outcome) {
          case AuthOutcome.success:
            break;
          case AuthOutcome.cancelled:
            return const LockChangeResult(false);
          case AuthOutcome.notSetUp:
            return const LockChangeResult(
              false,
              'Set up a fingerprint, face or screen lock in your phone '
              'settings first.',
            );
          case AuthOutcome.lockedOut:
            return const LockChangeResult(
              false,
              'Too many attempts. Try again later.',
            );
          case AuthOutcome.failed:
            return const LockChangeResult(
              false,
              'Could not verify you. Please try again.',
            );
        }

        final bool saved = await _settings.saveAppLockEnabled(true);
        if (!saved) {
          return const LockChangeResult(
            false,
            'Could not save this setting. Please try again.',
          );
        }

        _enabled = true;
        _locked = false;
        notifyListeners();
        return const LockChangeResult(true);
      }

      // Turning the lock off always requires confirmation when supported.
      if (await _service.isSupported()) {
        final AuthOutcome outcome = await _service.authenticate(
          'Confirm to turn off App lock',
        );
        switch (outcome) {
          case AuthOutcome.success:
          case AuthOutcome.notSetUp:
            // Without a working screen lock the lock cannot work anyway.
            break;
          case AuthOutcome.cancelled:
            return const LockChangeResult(false);
          case AuthOutcome.lockedOut:
            return const LockChangeResult(
              false,
              'Too many attempts. Try again later.',
            );
          case AuthOutcome.failed:
            return const LockChangeResult(
              false,
              'Could not verify you. Please try again.',
            );
        }
      }

      final bool saved = await _settings.saveAppLockEnabled(false);
      if (!saved) {
        return const LockChangeResult(
          false,
          'Could not save this setting. Please try again.',
        );
      }

      _enabled = false;
      _locked = false;
      _backgroundedAt = null;
      notifyListeners();
      return const LockChangeResult(true);
    } finally {
      _isAuthenticating = false;
      _lastAuthEnd = _clock();
      notifyListeners();
    }
  }

  Future<LockChangeResult> setTimeout(LockTimeout value) async {
    final bool saved = await _settings.saveLockTimeout(value);
    if (!saved) {
      return const LockChangeResult(
        false,
        'Could not save this setting. Please try again.',
      );
    }

    _timeout = value;
    notifyListeners();
    return const LockChangeResult(true);
  }

  @override
  void notifyListeners() {
    if (_disposed) {
      return;
    }
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
