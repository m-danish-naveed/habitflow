import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/providers/reminder_coordinator.dart';
import 'package:habitflow/services/notification_service.dart';
import 'package:habitflow/utils/reminder_plan.dart';

/// Stand-in service: records what the coordinator asks for.
class FakeNotificationService implements NotificationService {
  final List<List<PlannedReminder>> syncCalls = <List<PlannedReminder>>[];
  int cancelAllCalls = 0;
  int requestCalls = 0;

  bool enabled = true;
  bool permissionResult = true;

  /// When set, syncReminders waits for it before finishing.
  Completer<void>? gate;

  @override
  Future<void> syncReminders(List<PlannedReminder> plan) async {
    syncCalls.add(plan);
    if (gate != null) {
      await gate!.future;
    }
  }

  @override
  Future<void> cancelAllReminders() async {
    cancelAllCalls += 1;
  }

  @override
  Future<int> pendingReminderCount() async => 0;

  @override
  Future<bool> areEnabled() async => enabled;

  @override
  Future<bool> requestPermission() async {
    requestCalls += 1;
    return permissionResult;
  }

  @override
  Future<void> init() async {}

  @override
  Future<void> showNow({required String title, required String body}) async {}

  @override
  Future<void> scheduleTestIn(Duration delay) async {}
}

void main() {
  late FakeNotificationService fake;
  late ReminderCoordinator coordinator;

  Habit makeHabit({
    required String id,
    String? reminderTime = '08:30',
    List<int> days = const <int>[1],
    String title = 'Habit',
  }) {
    return Habit(
      id: id,
      title: title,
      category: 'Study',
      description: '',
      scheduledDays: days,
      reminderTime: reminderTime,
      isActive: true,
      createdAt: DateTime(2026, 11, 1),
    );
  }

  setUp(() {
    fake = FakeNotificationService();
    coordinator = ReminderCoordinator(fake);
  });

  group('ReminderCoordinator readiness', () {
    test('ready false does not sync', () async {
      coordinator.onChanged(
        uid: 'u1',
        habits: <Habit>[makeHabit(id: 'h1')],
        ready: false,
      );
      await coordinator.whenIdle();

      expect(fake.syncCalls, isEmpty);
    });

    test('ready true syncs the expected plan', () async {
      final Habit habit = makeHabit(id: 'h1');
      coordinator.onChanged(uid: 'u1', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();

      expect(fake.syncCalls.length, 1);
      final List<PlannedReminder> plan = fake.syncCalls.single;
      expect(plan.length, 1);
      expect(plan.single.habitId, 'h1');
      expect(plan.single.weekday, 1);
      expect(plan.single.hour, 8);
      expect(plan.single.minute, 30);
    });

    test('the same input does not sync twice', () async {
      final Habit habit = makeHabit(id: 'h1');

      coordinator.onChanged(uid: 'u1', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();
      coordinator.onChanged(uid: 'u1', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();

      expect(fake.syncCalls.length, 1);
    });

    test('a changed reminder time syncs again', () async {
      final Habit habit = makeHabit(id: 'h1');

      coordinator.onChanged(uid: 'u1', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();

      coordinator.onChanged(
        uid: 'u1',
        habits: <Habit>[habit.copyWith(reminderTime: '09:15')],
        ready: true,
      );
      await coordinator.whenIdle();

      expect(fake.syncCalls.length, 2);
      expect(fake.syncCalls.last.single.hour, 9);
      expect(fake.syncCalls.last.single.minute, 15);
    });

    test('removing the habit syncs an empty plan', () async {
      final Habit habit = makeHabit(id: 'h1');

      coordinator.onChanged(uid: 'u1', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();

      coordinator.onChanged(uid: 'u1', habits: <Habit>[], ready: true);
      await coordinator.whenIdle();

      expect(fake.syncCalls.length, 2);
      expect(fake.syncCalls.last, isEmpty);
    });
  });

  group('ReminderCoordinator logout', () {
    test('uid becoming null cancels everything once', () async {
      coordinator.onChanged(
        uid: 'u1',
        habits: <Habit>[makeHabit(id: 'h1')],
        ready: true,
      );
      await coordinator.whenIdle();

      coordinator.onChanged(uid: null, habits: <Habit>[], ready: false);
      await coordinator.whenIdle();

      expect(fake.cancelAllCalls, 1);
    });

    test('no user at the very start does nothing', () async {
      coordinator.onChanged(uid: null, habits: <Habit>[], ready: false);
      await coordinator.whenIdle();

      expect(fake.cancelAllCalls, 0);
      expect(fake.syncCalls, isEmpty);
    });
  });

  group('ReminderCoordinator users and overlap', () {
    test('a new uid syncs even with the same habits', () async {
      final Habit habit = makeHabit(id: 'h1');

      coordinator.onChanged(uid: 'u1', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();
      coordinator.onChanged(uid: 'u2', habits: <Habit>[habit], ready: true);
      await coordinator.whenIdle();

      expect(fake.syncCalls.length, 2);
    });

    test('only the first and newest overlapping requests run', () async {
      fake.gate = Completer<void>();

      coordinator.onChanged(
        uid: 'u1',
        habits: <Habit>[makeHabit(id: 'h1')],
        ready: true,
      );
      // These arrive while the first sync is still blocked.
      coordinator.onChanged(
        uid: 'u1',
        habits: <Habit>[makeHabit(id: 'h2')],
        ready: true,
      );
      coordinator.onChanged(
        uid: 'u1',
        habits: <Habit>[makeHabit(id: 'h3')],
        ready: true,
      );

      fake.gate!.complete();
      await coordinator.whenIdle();

      expect(fake.syncCalls.length, 2);
      expect(fake.syncCalls.first.single.habitId, 'h1');
      expect(fake.syncCalls.last.single.habitId, 'h3');
    });
  });

  group('ReminderCoordinator.ensurePermission', () {
    test('returns true without asking when already enabled', () async {
      fake.enabled = true;

      expect(await coordinator.ensurePermission(), isTrue);
      expect(fake.requestCalls, 0);
    });

    test('asks and returns the result when not enabled', () async {
      fake.enabled = false;
      fake.permissionResult = true;

      expect(await coordinator.ensurePermission(), isTrue);
      expect(fake.requestCalls, 1);
    });
  });
}
