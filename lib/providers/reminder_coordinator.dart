import '../models/habit.dart';
import '../services/notification_service.dart';
import '../utils/reminder_plan.dart';

/// Keeps the phone's scheduled reminders in sync with the habit list.
/// A plain class, not a ChangeNotifier: it holds no UI state.
class ReminderCoordinator {
  ReminderCoordinator(this._service);

  final NotificationService _service;

  bool _hadUser = false;
  String? _lastUid;
  String? _lastSignature;

  Future<void> Function()? _pending;
  Future<void>? _runner;

  void onChanged({
    required String? uid,
    required List<Habit> habits,
    required bool ready,
  }) {
    if (uid == null) {
      // Only cancel when a user was really seen before. At app start Firebase
      // briefly reports "no user" before restoring the saved session, and
      // cancelling there would wipe reminders for nothing.
      if (_hadUser) {
        _hadUser = false;
        _lastUid = null;
        _lastSignature = null;
        _enqueue(_service.cancelAllReminders);
      }
      return;
    }

    _hadUser = true;

    // Habits are still loading (or failed): syncing an empty list would wipe
    // the reminders, so wait until there is a real list.
    if (!ready) {
      return;
    }

    final List<PlannedReminder> plan = ReminderPlan.build(habits);
    final String signature =
        '$uid|${plan.map((reminder) => reminder.signature).join(',')}';

    final bool sameUid = uid == _lastUid;
    _lastUid = uid;

    if (sameUid && signature == _lastSignature) {
      return;
    }

    _enqueue(() async {
      await _service.syncReminders(plan);
      // Remember the signature only after the work really finished.
      _lastSignature = signature;
    });
  }

  /// True when notifications are allowed, asking for permission if needed.
  Future<bool> ensurePermission() async {
    if (await _service.areEnabled()) {
      return true;
    }
    return _service.requestPermission();
  }

  /// Completes when no work is running or waiting. Used by tests.
  Future<void> whenIdle() async {
    while (_runner != null) {
      await _runner;
    }
  }

  void _enqueue(Future<void> Function() action) {
    // Only the newest request matters, so a waiting one is replaced.
    _pending = action;
    _runner ??= _drain();
  }

  Future<void> _drain() async {
    while (_pending != null) {
      final Future<void> Function() action = _pending!;
      _pending = null;
      try {
        await action();
      } catch (_) {
        // Never throw into the widget tree.
      }
    }
    _runner = null;
  }
}
