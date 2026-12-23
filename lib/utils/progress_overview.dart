import '../models/habit.dart';
import 'date_keys.dart';

/// Done and scheduled counts for a period of time.
class PeriodTotal {
  const PeriodTotal({required this.done, required this.scheduled});

  final int done;
  final int scheduled;

  double? get rate => scheduled == 0 ? null : done / scheduled;
}

/// One clipped week inside a month, used by the weekly breakdown card.
class WeekPart {
  const WeekPart({
    required this.startDate,
    required this.endDate,
    required this.total,
  });

  final DateTime startDate;
  final DateTime endDate;
  final PeriodTotal total;
}

/// One habit's total inside a month.
class HabitPart {
  const HabitPart({required this.habit, required this.total});

  final Habit habit;
  final PeriodTotal total;
}

/// Monthly overview: totals, clipped weeks and per-habit rows.
class MonthOverview {
  const MonthOverview({
    required this.total,
    required this.weeks,
    required this.habits,
  });

  final PeriodTotal total;
  final List<WeekPart> weeks;
  final List<HabitPart> habits;
}

/// Works out monthly progress from data the app already loads (last 90 days).
class ProgressOverview {
  const ProgressOverview._();

  /// True when [habit] is planned on [day], respecting creation and activity.
  static bool scheduledOn(Habit habit, DateTime day) {
    if (!habit.isActive) {
      return false;
    }
    if (!habit.isScheduledOn(day)) {
      return false;
    }
    return !DateKeys.dateOnly(day).isBefore(DateKeys.dateOnly(habit.createdAt));
  }

  static MonthOverview month({
    required List<Habit> habits,
    required Map<String, Set<String>> completedByHabit,
    required DateTime month,
    required DateTime today,
    required DateTime cutoff,
  }) {
    final DateTime monthStart = DateTime(month.year, month.month, 1);
    final DateTime monthEnd = DateTime(month.year, month.month + 1, 0);
    final DateTime todayOnly = DateKeys.dateOnly(today);
    final DateTime cutoffOnly = DateKeys.dateOnly(cutoff);

    // Only count days inside the month, up to today, and within loaded data.
    final DateTime start = monthStart.isBefore(cutoffOnly)
        ? cutoffOnly
        : monthStart;
    final DateTime end = monthEnd.isAfter(todayOnly) ? todayOnly : monthEnd;

    if (end.isBefore(start)) {
      return const MonthOverview(
        total: PeriodTotal(done: 0, scheduled: 0),
        weeks: <WeekPart>[],
        habits: <HabitPart>[],
      );
    }

    final List<Habit> activeHabits = habits
        .where((Habit habit) => habit.isActive)
        .toList();
    final Map<String, List<int>> habitCounts = <String, List<int>>{
      for (final Habit habit in activeHabits) habit.id: <int>[0, 0],
    };
    final Map<String, List<int>> dayCounts = <String, List<int>>{};

    int totalDone = 0;
    int totalScheduled = 0;

    for (
      DateTime day = start;
      !day.isAfter(end);
      day = DateKeys.addDays(day, 1)
    ) {
      final String key = DateKeys.fromDate(day);
      int dayDone = 0;
      int dayScheduled = 0;

      for (final Habit habit in activeHabits) {
        if (!scheduledOn(habit, day)) {
          continue;
        }
        dayScheduled++;
        final bool done = (completedByHabit[habit.id] ?? const <String>{})
            .contains(key);
        if (done) {
          dayDone++;
          habitCounts[habit.id]![0]++;
        }
        habitCounts[habit.id]![1]++;
      }

      dayCounts[key] = <int>[dayDone, dayScheduled];
      totalDone += dayDone;
      totalScheduled += dayScheduled;
    }

    final List<WeekPart> weeks = <WeekPart>[];
    for (
      DateTime weekStart = DateKeys.startOfWeek(start);
      !weekStart.isAfter(end);
      weekStart = DateKeys.addDays(weekStart, 7)
    ) {
      final DateTime rangeStart = weekStart.isBefore(start) ? start : weekStart;
      final DateTime weekEnd = DateKeys.addDays(weekStart, 6);
      final DateTime rangeEnd = weekEnd.isAfter(end) ? end : weekEnd;

      int weekDone = 0;
      int weekScheduled = 0;
      for (
        DateTime day = rangeStart;
        !day.isAfter(rangeEnd);
        day = DateKeys.addDays(day, 1)
      ) {
        final List<int> counts = dayCounts[DateKeys.fromDate(day)]!;
        weekDone += counts[0];
        weekScheduled += counts[1];
      }

      weeks.add(
        WeekPart(
          startDate: rangeStart,
          endDate: rangeEnd,
          total: PeriodTotal(done: weekDone, scheduled: weekScheduled),
        ),
      );
    }

    final List<HabitPart> habitParts = <HabitPart>[];
    for (final Habit habit in activeHabits) {
      final List<int> counts = habitCounts[habit.id]!;
      if (counts[1] == 0) {
        continue;
      }
      habitParts.add(
        HabitPart(
          habit: habit,
          total: PeriodTotal(done: counts[0], scheduled: counts[1]),
        ),
      );
    }

    return MonthOverview(
      total: PeriodTotal(done: totalDone, scheduled: totalScheduled),
      weeks: weeks,
      habits: habitParts,
    );
  }
}
