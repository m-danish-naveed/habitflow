// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/habit.dart';
import '../services/habit_service.dart';

/// Habit state for the UI plus the add/update/delete actions.
/// Screens watch this class; it is the only habit thing they talk to.
class HabitProvider extends ChangeNotifier {
  HabitProvider(
    this._habitService, {
    Duration saveGrace = const Duration(seconds: 3),
  }) : _saveGrace = saveGrace;

  static const String _loadErrorMessage =
      "Couldn't load your habits. Check your connection and try again.";

  final HabitService _habitService;
  final Duration _saveGrace;

  StreamSubscription<List<Habit>>? _subscription;
  String? _uid;

  List<Habit> _habits = <Habit>[];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isSaving = false;
  String? _actionError;

  /// Read-only view so screens cannot mutate the list by accident.
  List<Habit> get habits => List<Habit>.unmodifiable(_habits);

  /// True from the moment a user is set until the first snapshot or error.
  bool get isLoading => _isLoading;

  /// Error from the live stream (loading the list).
  String? get errorMessage => _errorMessage;

  /// True while an add, update or delete is running.
  bool get isSaving => _isSaving;

  /// Error from the last add, update or delete.
  String? get actionError => _actionError;

  /// Switches the loaded data to the given user, or clears it on logout.
  void updateUser(String? uid) {
    if (uid == _uid) {
      return; // Same user: nothing to reload.
    }

    _subscription?.cancel();
    _subscription = null;
    _uid = uid;

    if (uid == null) {
      _habits = <Habit>[];
      _isLoading = false;
      _errorMessage = null;
      _isSaving = false;
      _actionError = null;
      return;
    }

    _isLoading = true;
    _errorMessage = null;

    // No notifyListeners() in this method: it runs from
    // ChangeNotifierProxyProvider.update while the widget tree is building,
    // and notifying there would throw. The stream callbacks notify instead.
    _subscribe(uid);
  }

  /// Tries the current user's stream again after a load error.
  void retry() {
    final String? uid = _uid;
    if (uid == null) {
      return;
    }

    _subscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    _subscribe(uid);
    notifyListeners();
  }

  /// Opens the live stream for [uid] and updates state on every snapshot.
  void _subscribe(String uid) {
    _subscription = _habitService.habitsStream(uid).listen(
      (List<Habit> habits) {
        _habits = habits;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        // Keep the old list visible; only report that loading failed.
        _isLoading = false;
        _errorMessage = _loadErrorMessage;
        notifyListeners();
      },
    );
  }

  /// Creates a habit. Returns true on success.
  Future<bool> addHabit(Habit habit) {
    return _run(
      (uid) async {
        await _habitService.addHabit(uid, habit);
      },
      queueable: true,
    );
  }

  /// Updates a habit. Returns true on success.
  Future<bool> updateHabit(Habit habit) {
    return _run(
      (uid) => _habitService.updateHabit(uid, habit),
      queueable: true,
    );
  }

  /// Deletes a habit and its completions. Returns true on success.
  Future<bool> deleteHabit(String habitId) {
    return _run((uid) => _habitService.deleteHabit(uid, habitId));
  }

  /// One shared path for the write actions.
  /// Returns a bool so a screen can close a form or show a message based on it.
  Future<bool> _run(
    Future<void> Function(String uid) action, {
    bool queueable = false,
  }) async {
    final String? uid = _uid;

    // No user, or another write already running: ignore the tap.
    if (uid == null || _isSaving) {
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      if (queueable) {
        // Firestore applies a write to its local cache at once and syncs it
        // later, so after this grace period the data is saved on the phone.
        // Errors inside the grace period (e.g. permission-denied) still reach
        // the user; a later error is ignored by the timeout.
        await action(uid).timeout(_saveGrace, onTimeout: () {});
      } else {
        await action(uid);
      }
      return true;
    } on HabitFailure catch (failure) {
      _actionError = failure.message;
      return false;
    } catch (_) {
      _actionError = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Hides the last action error once the user has seen it.
  void clearActionError() {
    if (_actionError == null) {
      return; // Nothing to clear, so no needless rebuild.
    }
    _actionError = null;
    notifyListeners();
  }

  /// Finds a habit by document id, or null when it is gone.
  Habit? habitById(String id) {
    for (final habit in _habits) {
      if (habit.id == id) {
        return habit;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
