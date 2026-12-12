import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/utils/weekly_stats.dart';

void main() {
  final DateTime weekStart = DateTime(2026, 12, 7); // Monday
  final DateTime today = DateTime(2026, 12, 12); // Saturday

  Habit makeHabit({
    required String id,
    List<int> days = const <int>[1, 2, 3, 4, 5, 6, 7],
    DateTime? createdAt,
    bool isActive = true,
  }) {
    return Habit(
      id: id,
      title: 'Habit $id',
      category: 'Study',
      description: '',
      scheduledDays: days,
      reminderTime: null,
      isActive: isActive,
      createdAt: createdAt ?? DateTime(2026, 11, 1),
    );
  }

  WeekSummary compute({
    required List<Habit> habits,
    Map<String, Set<String>> completed = const <String, Set<String>>{},
    DateTime? start,
    DateTime? now,
  }) {
    return WeeklyStats.compute(
      habits: habits,
      completedByHabit: completed,
      weekStart: start ?? weekStart,
      today: now ?? today,
    );
  }

  group('WeeklyStats empty week', () {
    test('no habits gives zero for everything', () {
      final WeekSummary summary = compute(habits: <Habit>[]);

      for (final DayStat day in summary.days) {
        expect(day.scheduled, 0);
        expect(day.done, 0);
        expect(day.rate, isNull);
      }
      expect(summary.totalScheduled, 0);
      expect(summary.totalDone, 0);
      expect(summary.rate, isNull);
    });
  });

  group('WeeklyStats every day habit', () {
    test('counts each day and excludes the future', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1')],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-07', '2026-12-08', '2026-12-09'},
        },
      );

      // Monday to Wednesday are fully done.
      for (int i = 0; i < 3; i++) {
        expect(summary.days[i].rate, 1.0);
      }
      // Thursday, Friday and Saturday are scheduled but not done.
      for (int i = 3; i < 6; i++) {
        expect(summary.days[i].scheduled, 1);
        expect(summary.days[i].done, 0);
        expect(summary.days[i].rate, 0.0);
      }
      // Sunday is in the future.
      expect(summary.days[6].isFuture, isTrue);
      expect(summary.days[6].scheduled, 0);

      expect(summary.totalScheduled, 6);
      expect(summary.totalDone, 3);
      expect(summary.rate, 0.5);
    });
  });

  group('WeeklyStats scheduled days', () {
    test('a three day habit only counts its own days', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1', days: const <int>[1, 3, 5])],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-07', '2026-12-09', '2026-12-11'},
        },
      );

      expect(summary.days[1].scheduled, 0); // Tuesday
      expect(summary.days[1].rate, isNull);
      expect(summary.totalScheduled, 3);
      expect(summary.totalDone, 3);
      expect(summary.rate, 1.0);
    });

    test('a completion on a non-scheduled day is ignored', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1', days: const <int>[1, 3, 5])],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-08'}, // Tuesday
        },
      );

      expect(summary.days[1].scheduled, 0);
      expect(summary.days[1].done, 0);
      expect(summary.totalScheduled, 3);
      expect(summary.totalDone, 0);
    });
  });

  group('WeeklyStats habit creation date', () {
    test('does not count days before the habit existed', () {
      final WeekSummary summary = compute(
        habits: <Habit>[
          makeHabit(id: 'h1', createdAt: DateTime(2026, 12, 10)),
        ],
        completed: <String, Set<String>>{'h1': <String>{'2026-12-10'}},
      );

      expect(summary.days[0].scheduled, 0); // Monday
      expect(summary.days[1].scheduled, 0); // Tuesday
      expect(summary.days[2].scheduled, 0); // Wednesday
      expect(summary.days[3].scheduled, 1); // Thursday
      expect(summary.days[3].done, 1);
      expect(summary.days[4].scheduled, 1); // Friday
      expect(summary.days[4].done, 0);
      expect(summary.days[5].scheduled, 1); // Saturday
      expect(summary.days[5].done, 0);

      expect(summary.totalScheduled, 3);
      expect(summary.totalDone, 1);
    });
  });

  group('WeeklyStats habit flags and maps', () {
    test('an inactive habit is excluded entirely', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1', isActive: false)],
        completed: <String, Set<String>>{'h1': <String>{'2026-12-07'}},
      );

      expect(summary.totalScheduled, 0);
      expect(summary.totalDone, 0);
      expect(summary.rate, isNull);
    });

    test('a habit missing from the map has no completions', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1')],
      );

      expect(summary.totalScheduled, 6);
      expect(summary.totalDone, 0);
    });

    test('two habits add up on the same day', () {
      final WeekSummary summary = compute(
        habits: <Habit>[
          makeHabit(id: 'h1'),
          makeHabit(id: 'h2', days: const <int>[1, 3, 5]),
        ],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-07'},
          'h2': <String>{'2026-12-07'},
        },
      );

      expect(summary.days[0].scheduled, 2);
      expect(summary.days[0].done, 2);
      expect(summary.days[0].rate, 1.0);
      expect(summary.days[1].scheduled, 1);
      expect(summary.days[1].rate, 0.0);
    });
  });

  group('WeeklyStats whole weeks', () {
    test('a future week is all future with zero totals', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1')],
        start: DateTime(2026, 12, 14),
      );

      for (final DayStat day in summary.days) {
        expect(day.isFuture, isTrue);
        expect(day.scheduled, 0);
        expect(day.done, 0);
      }
      expect(summary.totalScheduled, 0);
      expect(summary.totalDone, 0);
      expect(summary.rate, isNull);
    });

    test('a fully past week counts all seven days', () {
      final WeekSummary summary = compute(
        habits: <Habit>[makeHabit(id: 'h1')],
        start: DateTime(2026, 11, 30),
      );

      for (final DayStat day in summary.days) {
        expect(day.isFuture, isFalse);
      }
      expect(summary.totalScheduled, 7);
    });
  });
}
