import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/habit.dart';
import '../services/completion_service.dart';
import '../utils/date_keys.dart';
import '../utils/streak_calculator.dart';

/// Live completion state for every habit, plus the tick action.
class CompletionProvider extends ChangeNotifier {
  CompletionProvider(this._service, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// How far back completions are loaded.
  static const int windowDays = 90;
  static const String _loadErrorMessage =
      "Couldn't load your progress. Check your connection and try again.";

  final CompletionService _service;
  final DateTime Function() _clock;

  final Map<String, StreamSubscription<Set<String>>> _subs =
      <String, StreamSubscription<Set<String>>>{};
  final Map<String, Set<String>> _completed = <String, Set<String>>{};
  final Set<String> _loaded = <String>{};
  List<String> _habitIds = <String>[];

  String? _uid;
  String? _errorMessage;
  String? _actionError;

  /// First key inside the 90-day window, inclusive.
  static String cutoffKeyFor(DateTime today) {
    return DateKeys.fromDate(
      DateKeys.addDays(DateKeys.dateOnly(today), -(windowDays - 1)),
    );
  }

  /// True while any subscribed habit has not produced its first snapshot.
  bool get isLoading {
    for (final String id in _subs.keys) {
      if (!_loaded.contains(id)) {
        return true;
      }
    }
    return false;
  }

  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  /// Completed keys for one habit, empty when nothing is loaded.
  Set<String> keysFor(String habitId) {
    return Set<String>.unmodifiable(
      _completed[habitId] ?? const <String>{},
    );
  }

  bool isCompleted(String habitId, DateTime date) {
    return keysFor(habitId).contains(DateKeys.fromDate(date));
  }

  /// Current and best streak for a habit.
  StreakResult streakFor(Habit habit, DateTime today) {
    return StreakCalculator.calculate(
      scheduledDays: habit.scheduledDays,
      completedDateKeys: keysFor(habit.id),
      today: today,
    );
  }

  /// The streak the habit would have if [today] were ticked.
  /// Used to predict a milestone before the write finishes. The stored set is
  /// copied and never modified.
  StreakResult streakIfCompleted(Habit habit, DateTime today) {
    final Set<String> predicted = <String>{
      ...keysFor(habit.id),
      DateKeys.fromDate(today),
    };

    return StreakCalculator.calculate(
      scheduledDays: habit.scheduledDays,
      completedDateKeys: predicted,
      today: today,
    );
  }

  /// Keeps one listener per habit, following the user and the habit list.
  void updateHabits(String? uid, List<Habit> habits) {
    if (uid != _uid) {
      _cancelAll();
      _completed.clear();
      _loaded.clear();
      _errorMessage = null;
      _actionError = null;
      _uid = uid;
    }

    final List<String> ids = habits.map((habit) => habit.id).toList();
    _habitIds = ids;

    if (uid == null) {
      return;
    }

    // Stop listening to habits that were deleted or are no longer listed.
    for (final String id in _subs.keys.toList()) {
      if (!ids.contains(id)) {
        _subs.remove(id)!.cancel();
        _completed.remove(id);
        _loaded.remove(id);
      }
    }

    // New habits get a listener; existing ones keep the one they already have.
    final String fromKey = cutoffKeyFor(_clock());
    for (final String id in ids) {
      if (_subs.containsKey(id)) {
        continue;
      }
      _subscribe(uid, id, fromKey);
    }

    // No notifyListeners() here: this runs from ChangeNotifierProxyProvider2
    // while the widget tree is building. The stream callbacks notify instead.
  }

  /// Tries every subscription again after a load error.
  void retry() {
    final String? uid = _uid;
    if (uid == null) {
      return;
    }

    _cancelAll();
    _loaded.clear();
    _errorMessage = null;

    final String fromKey = cutoffKeyFor(_clock());
    for (final String id in _habitIds) {
      _subscribe(uid, id, fromKey);
    }
    notifyListeners();
  }

  void _subscribe(String uid, String id, String fromKey) {
    _subs[id] = _service.completedDatesStream(uid, id, fromKey).listen(
      (Set<String> keys) {
        _completed[id] = keys;
        _loaded.add(id);
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loaded.add(id);
        _errorMessage = _loadErrorMessage;
        notifyListeners();
      },
    );
  }

  /// Ticks or unticks one day for a habit. Returns true on success.
  Future<bool> toggle(Habit habit, DateTime date) async {
    final String? uid = _uid;
    if (uid == null) {
      return false;
    }

    final String key = DateKeys.fromDate(date);
    final bool wasCompleted = isCompleted(habit.id, date);

    // No loading flag on purpose: Firestore applies the write to its local
    // cache immediately and the listener emits the change at once, so the
    // tick appears instantly. The awaited write can take longer (offline),
    // and must never block the screen. Both operations are idempotent, so a
    // quick double tap is safe.
    try {
      if (wasCompleted) {
        await _service.unmarkCompleted(uid, habit.id, key);
      } else {
        await _service.markCompleted(uid, habit.id, key);
      }
      return true;
    } on CompletionFailure catch (failure) {
      _actionError = failure.message;
      notifyListeners();
      return false;
    } catch (_) {
      _actionError = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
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

  void _cancelAll() {
    for (final StreamSubscription<Set<String>> sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
  }

  @override
  void dispose() {
    _cancelAll();
    super.dispose();
  }
}
