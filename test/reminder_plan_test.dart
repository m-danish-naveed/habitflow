import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/utils/reminder_plan.dart';

void main() {
  Habit makeHabit({
    required String id,
    List<int> days = const <int>[1, 3, 5],
    String? reminderTime = '08:30',
    bool isActive = true,
    String title = 'Habit',
  }) {
    return Habit(
      id: id,
      title: title,
      category: 'Study',
      description: '',
      scheduledDays: days,
      reminderTime: reminderTime,
      isActive: isActive,
      createdAt: DateTime(2026, 11, 1),
    );
  }

  group('ReminderPlan.stableHash', () {
    test('matches published FNV-1a vectors', () {
      expect(ReminderPlan.stableHash('a'), 0xE40C292C);
      expect(ReminderPlan.stableHash('foobar'), 0xBF9CF968);
    });

    test('is deterministic', () {
      expect(
        ReminderPlan.stableHash('habitflow'),
        ReminderPlan.stableHash('habitflow'),
      );
    });
  });

  group('ReminderPlan.notificationId', () {
    test('stays inside the Android id range', () {
      for (final String habitId in <String>['a', 'h1', 'habit-123', 'zzz']) {
        for (int weekday = 1; weekday <= 7; weekday++) {
          final int id = ReminderPlan.notificationId(habitId, weekday);
          expect(id, greaterThanOrEqualTo(1000));
          expect(id, lessThanOrEqualTo(2147483647));
        }
      }
    });

    test('different weekdays give different ids', () {
      expect(
        ReminderPlan.notificationId('h1', 1),
        isNot(ReminderPlan.notificationId('h1', 2)),
      );
    });

    test('the same input gives the same id', () {
      expect(
        ReminderPlan.notificationId('h1', 3),
        ReminderPlan.notificationId('h1', 3),
      );
    });

    test('different habits give different ids', () {
      expect(
        ReminderPlan.notificationId('h1', 3),
        isNot(ReminderPlan.notificationId('h2', 3)),
      );
    });
  });

  group('ReminderPlan.build', () {
    test('creates one reminder per scheduled day', () {
      final List<PlannedReminder> plan = ReminderPlan.build(<Habit>[
        makeHabit(id: 'h1', days: const <int>[1, 3, 5]),
      ]);

      expect(plan.length, 3);
      expect(plan.map((r) => r.weekday), <int>[1, 3, 5]);
      for (final PlannedReminder reminder in plan) {
        expect(reminder.hour, 8);
        expect(reminder.minute, 30);
        expect(reminder.title, 'Habit');
        expect(
          reminder.body,
          'Time for your habit. Keep your streak going!',
        );
      }
    });

    test('skips habits without a reminder time', () {
      expect(
        ReminderPlan.build(<Habit>[makeHabit(id: 'h1', reminderTime: null)]),
        isEmpty,
      );
    });

    test('skips an invalid reminder time', () {
      expect(
        ReminderPlan.build(<Habit>[makeHabit(id: 'h1', reminderTime: '25:00')]),
        isEmpty,
      );
    });

    test('skips inactive habits', () {
      expect(
        ReminderPlan.build(<Habit>[makeHabit(id: 'h1', isActive: false)]),
        isEmpty,
      );
    });

    test('skips habits with no scheduled days', () {
      expect(
        ReminderPlan.build(<Habit>[makeHabit(id: 'h1', days: <int>[])]),
        isEmpty,
      );
    });

    test('ignores junk weekdays', () {
      final List<PlannedReminder> plan = ReminderPlan.build(<Habit>[
        makeHabit(id: 'h1', days: const <int>[0, 8, 3]),
      ]);

      expect(plan.length, 1);
      expect(plan.single.weekday, 3);
    });

    test('duplicate days give one reminder', () {
      final List<PlannedReminder> plan = ReminderPlan.build(<Habit>[
        makeHabit(id: 'h1', days: const <int>[3, 3]),
      ]);

      expect(plan.length, 1);
    });

    test('sorts by habit id then weekday', () {
      final List<PlannedReminder> plan = ReminderPlan.build(<Habit>[
        makeHabit(id: 'b', days: const <int>[5, 1]),
        makeHabit(id: 'a', days: const <int>[3, 1]),
      ]);

      expect(
        plan.map((r) => '${r.habitId}${r.weekday}'),
        <String>['a1', 'a3', 'b1', 'b5'],
      );
    });
  });

  group('ReminderPlan.nextOccurrence', () {
    final DateTime now = DateTime(2026, 12, 12, 10, 0); // Saturday

    test('a past time today moves to next week', () {
      expect(
        ReminderPlan.nextOccurrence(
          weekday: 6,
          hour: 9,
          minute: 0,
          now: now,
        ),
        DateTime(2026, 12, 19, 9, 0),
      );
    });

    test('a later time today stays today', () {
      expect(
        ReminderPlan.nextOccurrence(
          weekday: 6,
          hour: 11,
          minute: 0,
          now: now,
        ),
        DateTime(2026, 12, 12, 11, 0),
      );
    });

    test('the coming Monday is in two days', () {
      expect(
        ReminderPlan.nextOccurrence(
          weekday: 1,
          hour: 8,
          minute: 0,
          now: now,
        ),
        DateTime(2026, 12, 14, 8, 0),
      );
    });

    test('exactly now moves to next week', () {
      expect(
        ReminderPlan.nextOccurrence(
          weekday: 6,
          hour: 10,
          minute: 0,
          now: now,
        ),
        DateTime(2026, 12, 19, 10, 0),
      );
    });

    test('the coming Sunday is tomorrow', () {
      expect(
        ReminderPlan.nextOccurrence(
          weekday: 7,
          hour: 7,
          minute: 0,
          now: now,
        ),
        DateTime(2026, 12, 13, 7, 0),
      );
    });

    test('crosses the year end', () {
      expect(
        ReminderPlan.nextOccurrence(
          weekday: 5,
          hour: 8,
          minute: 0,
          now: DateTime(2026, 12, 30, 12, 0),
        ),
        DateTime(2027, 1, 1, 8, 0),
      );
    });
  });
}
