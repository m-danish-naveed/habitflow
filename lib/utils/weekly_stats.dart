import '../models/habit.dart';
import 'date_keys.dart';

/// One day of a week: how much was scheduled and how much was done.
class DayStat {
  const DayStat({
    required this.date,
    required this.scheduled,
    required this.done,
    required this.isFuture,
  });

  final DateTime date;
  final int scheduled;
  final int done;

  /// True for days after today; they are not counted yet.
  final bool isFuture;

  /// Null when nothing was scheduled, so the chart can leave the bar empty.
  double? get rate => scheduled == 0 ? null : done / scheduled;
}

/// The seven days of a week plus their totals.
class WeekSummary {
  const WeekSummary({
    required this.days,
    required this.totalScheduled,
    required this.totalDone,
  });

  final List<DayStat> days;
  final int totalScheduled;
  final int totalDone;

  double? get rate => totalScheduled == 0 ? null : totalDone / totalScheduled;
}

/// Works out weekly completion numbers from data the app already holds.
class WeeklyStats {
  const WeeklyStats._();

  static WeekSummary compute({
    required List<Habit> habits,
    required Map<String, Set<String>> completedByHabit,
    required DateTime weekStart,
    required DateTime today,
  }) {
    final DateTime todayOnly = DateKeys.dateOnly(today);
    final List<DayStat> days = <DayStat>[];
    int totalScheduled = 0;
    int totalDone = 0;

    for (int i = 0; i < 7; i++) {
      final DateTime day = DateKeys.addDays(weekStart, i);
      final bool isFuture = day.isAfter(todayOnly);

      int scheduled = 0;
      int done = 0;

      if (!isFuture) {
        for (final Habit habit in habits) {
          // Inactive habits are not part of the plan at all.
          if (!habit.isActive) {
            continue;
          }
          // Only days the habit runs on can count.
          if (!habit.isScheduledOn(day)) {
            continue;
          }
          // A habit cannot be expected before it existed, otherwise a habit
          // created today would look like it was missed all week.
          if (day.isBefore(DateKeys.dateOnly(habit.createdAt))) {
            continue;
          }

          scheduled++;
          final Set<String> completed =
              completedByHabit[habit.id] ?? const <String>{};
          if (completed.contains(DateKeys.fromDate(day))) {
            done++;
          }
        }

        // Totals cover finished-or-started days only; future days are not
        // failures yet, so they stay out of both sums.
        totalScheduled += scheduled;
        totalDone += done;
      }

      days.add(
        DayStat(
          date: day,
          scheduled: scheduled,
          done: done,
          isFuture: isFuture,
        ),
      );
    }

    return WeekSummary(
      days: days,
      totalScheduled: totalScheduled,
      totalDone: totalDone,
    );
  }
}
