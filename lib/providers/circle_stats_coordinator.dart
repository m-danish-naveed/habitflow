import '../models/habit.dart';
import '../models/member_stats.dart';
import '../services/circle_service.dart';
import '../utils/date_keys.dart';
import '../utils/member_stats_calculator.dart';

/// Publishes this user's stats to every circle they belong to.
/// A plain class, not a ChangeNotifier: it has no UI state.
class CircleStatsCoordinator {
  CircleStatsCoordinator(this._service, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final CircleService _service;
  final DateTime Function() _clock;

  String? _uid;
  String _displayName = '';
  List<Habit> _habits = <Habit>[];
  Map<String, Set<String>> _completedByHabit = <String, Set<String>>{};
  bool _ready = false;
  List<String> _circleIds = <String>[];
  bool _hasInputs = false;

  String? _lastSignature;
  Future<void>? _runner;
  Future<void> Function()? _pending;

  void onChanged({
    required String? uid,
    required String displayName,
    required List<Habit> habits,
    required Map<String, Set<String>> completedByHabit,
    required bool ready,
    required List<String> circleIds,
  }) {
    final bool uidChanged = uid != _uid;

    _uid = uid;
    _displayName = displayName;
    _habits = habits;
    _completedByHabit = completedByHabit;
    _ready = ready;
    _circleIds = circleIds;
    _hasInputs = true;

    if (uidChanged) {
      _lastSignature = null;
    }

    if (uid == null) {
      _lastSignature = null;
      _hasInputs = false;
      return;
    }

    // Syncing before the habit and completion listeners have loaded would
    // publish a streak of 0 to friends.
    if (!ready || circleIds.isEmpty) {
      return;
    }

    final MemberStats stats = MemberStatsCalculator.compute(
      displayName: displayName,
      habits: habits,
      completedByHabit: completedByHabit,
      today: DateKeys.dateOnly(_clock()),
    );

    final List<String> sortedIds = List<String>.from(circleIds)..sort();
    final String signature = '${stats.signature}#${sortedIds.join(',')}';

    if (signature == _lastSignature) {
      return;
    }

    final String capturedUid = uid;
    final List<String> capturedIds = List<String>.from(sortedIds);

    // Only the newest request matters, so a waiting one is replaced.
    _enqueue(() async {
      await _service.updateMyStats(
        uid: capturedUid,
        circleIds: capturedIds,
        stats: stats,
      );
      // Remember the signature only after a successful sync.
      _lastSignature = signature;
    });
  }

  /// The stats that would be written right now, or null when not ready.
  MemberStats? currentStats() {
    if (_uid == null || !_ready) {
      return null;
    }

    return MemberStatsCalculator.compute(
      displayName: _displayName,
      habits: _habits,
      completedByHabit: _completedByHabit,
      today: DateKeys.dateOnly(_clock()),
    );
  }

  /// Re-runs the last inputs, for a new day or when the app resumes.
  void refresh() {
    if (!_hasInputs) {
      return;
    }

    onChanged(
      uid: _uid,
      displayName: _displayName,
      habits: _habits,
      completedByHabit: _completedByHabit,
      ready: _ready,
      circleIds: _circleIds,
    );
  }

  /// Completes when no work is running or waiting. Used by tests.
  Future<void> whenIdle() async {
    while (_runner != null) {
      await _runner;
    }
  }

  void _enqueue(Future<void> Function() action) {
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
        // Never throw into the widget tree. A failed sync is retried the next
        // time the inputs change, because the signature was not stored.
      }
    }
    _runner = null;
  }
}
