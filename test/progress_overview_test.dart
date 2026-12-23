import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/utils/progress_overview.dart';

void main() {
  Habit makeHabit({
    required String id,
    List<int> days = const <int>[1, 2, 3, 4, 5, 6, 7],
    required DateTime createdAt,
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
      createdAt: createdAt,
    );
  }

  test('month overview counts totals, weeks and habits up to today', () {
    final Habit daily = makeHabit(id: 'a', createdAt: DateTime(2026, 12, 1));
    final Habit weekdays = makeHabit(
      id: 'b',
      days: const <int>[1, 2, 3, 4, 5],
      createdAt: DateTime(2026, 12, 10),
    );
    final Habit inactive = makeHabit(
      id: 'c',
      createdAt: DateTime(2026, 12, 1),
      isActive: false,
    );

    final MonthOverview overview = ProgressOverview.month(
      habits: <Habit>[daily, weekdays, inactive],
      completedByHabit: <String, Set<String>>{
        'a': <String>{'2026-12-01', '2026-12-02', '2026-12-10', '2026-12-15'},
        'b': <String>{'2026-12-10', '2026-12-11'},
        'c': <String>{'2026-12-01'},
      },
      month: DateTime(2026, 12, 1),
      today: DateTime(2026, 12, 18),
      cutoff: DateTime(2026, 10, 1),
    );

    // A runs 1-18 (18 days), B runs weekdays 10-18 (7 days).
    expect(overview.total.scheduled, 25);
    expect(overview.total.done, 6);
    expect(overview.total.rate, closeTo(6 / 25, 0.0001));

    expect(overview.weeks.length, 3);
    expect(overview.weeks[0].startDate, DateTime(2026, 12, 1));
    expect(overview.weeks[0].endDate, DateTime(2026, 12, 6));
    expect(overview.weeks[0].total.scheduled, 6);
    expect(overview.weeks[0].total.done, 2);

    expect(overview.weeks[1].startDate, DateTime(2026, 12, 7));
    expect(overview.weeks[1].endDate, DateTime(2026, 12, 13));
    expect(overview.weeks[1].total.scheduled, 9);
    expect(overview.weeks[1].total.done, 3);

    expect(overview.weeks[2].startDate, DateTime(2026, 12, 14));
    expect(overview.weeks[2].endDate, DateTime(2026, 12, 18));
    expect(overview.weeks[2].total.scheduled, 10);
    expect(overview.weeks[2].total.done, 1);

    expect(overview.habits.length, 2);
    expect(overview.habits[0].habit.id, 'a');
    expect(overview.habits[0].total.scheduled, 18);
    expect(overview.habits[0].total.done, 4);
    expect(overview.habits[1].habit.id, 'b');
    expect(overview.habits[1].total.scheduled, 7);
    expect(overview.habits[1].total.done, 2);
  });

  test('month overview clamps to the loaded cutoff', () {
    final Habit daily = makeHabit(id: 'a', createdAt: DateTime(2026, 11, 1));

    final MonthOverview overview = ProgressOverview.month(
      habits: <Habit>[daily],
      completedByHabit: <String, Set<String>>{
        'a': <String>{'2026-12-10', '2026-12-12'},
      },
      month: DateTime(2026, 12, 1),
      today: DateTime(2026, 12, 18),
      cutoff: DateTime(2026, 12, 10),
    );

    expect(overview.total.scheduled, 9);
    expect(overview.total.done, 2);
    expect(overview.weeks.first.startDate, DateTime(2026, 12, 10));
  });

  test('month with no days in range gives an empty overview', () {
    final Habit daily = makeHabit(id: 'a', createdAt: DateTime(2026, 11, 1));

    final MonthOverview overview = ProgressOverview.month(
      habits: <Habit>[daily],
      completedByHabit: const <String, Set<String>>{},
      month: DateTime(2026, 10, 1),
      today: DateTime(2026, 12, 18),
      cutoff: DateTime(2026, 11, 1),
    );

    expect(overview.total.scheduled, 0);
    expect(overview.total.rate, isNull);
    expect(overview.weeks, isEmpty);
    expect(overview.habits, isEmpty);
  });

  test('scheduledOn respects activity, weekdays and creation date', () {
    final Habit habit = makeHabit(
      id: 'a',
      days: const <int>[1, 3],
      createdAt: DateTime(2026, 12, 2),
    );

    // Dec 1 is before creation.
    expect(ProgressOverview.scheduledOn(habit, DateTime(2026, 12, 1)), isFalse);
    // Dec 2 is Wednesday (day 3), on or after creation.
    expect(ProgressOverview.scheduledOn(habit, DateTime(2026, 12, 2)), isTrue);
    // Dec 3 is Thursday, not scheduled.
    expect(ProgressOverview.scheduledOn(habit, DateTime(2026, 12, 3)), isFalse);
  });
}
