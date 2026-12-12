import '../models/habit.dart';
import 'reminder_time.dart';

/// One weekly notification to schedule.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.habitId,
    required this.weekday,
    required this.hour,
    required this.minute,
    required this.title,
    required this.body,
  });

  final int id;
  final String habitId;

  /// 1 = Monday ... 7 = Sunday, same as DateTime.weekday.
  final int weekday;
  final int hour;
  final int minute;
  final String title;
  final String body;

  /// Used to detect whether anything that matters changed.
  String get signature => '$id|$weekday|$hour|$minute|$title';
}

/// Turns habits into the weekly notifications that should be scheduled.
class ReminderPlan {
  const ReminderPlan._();

  /// ids 1 and 2 are reserved for the test notifications.
  static const int firstHabitId = 1000;

  /// 32-bit FNV-1a.
  /// Dart's String.hashCode is not stable between app runs, and notification
  /// ids must stay the same every time the app schedules them.
  static int stableHash(String input) {
    int hash = 0x811C9DC5;
    for (final int unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Always above 1000 and below 2^31 (Android's notification id limit),
  /// with seven neighbouring ids per habit, one per weekday.
  /// Accepted limitation: two habits can share a hash with odds of roughly
  /// one in tens of millions.
  static int notificationId(String habitId, int weekday) {
    return firstHabitId + (stableHash(habitId) % 100000000) * 10 + weekday;
  }

  /// Builds the full weekly plan for the given habits.
  static List<PlannedReminder> build(List<Habit> habits) {
    final List<PlannedReminder> plan = <PlannedReminder>[];

    for (final Habit habit in habits) {
      if (!habit.isActive) {
        continue;
      }
      final ({int hour, int minute})? time = ReminderTime.parse(
        habit.reminderTime,
      );
      if (time == null || habit.scheduledDays.isEmpty) {
        continue;
      }

      // Ignore junk values and duplicates; only real weekdays count.
      final Set<int> weekdays = habit.scheduledDays
          .where((day) => day >= 1 && day <= 7)
          .toSet();

      for (final int weekday in weekdays) {
        plan.add(
          PlannedReminder(
            id: notificationId(habit.id, weekday),
            habitId: habit.id,
            weekday: weekday,
            hour: time.hour,
            minute: time.minute,
            title: habit.title,
            body: 'Time for your habit. Keep your streak going!',
          ),
        );
      }
    }

    // A stable order keeps signatures and tests predictable.
    plan.sort((a, b) {
      final int byHabit = a.habitId.compareTo(b.habitId);
      if (byHabit != 0) {
        return byHabit;
      }
      return a.weekday.compareTo(b.weekday);
    });

    return plan;
  }

  /// The first date-time strictly after [now] on [weekday] at hour:minute.
  static DateTime nextOccurrence({
    required int weekday,
    required int hour,
    required int minute,
    required DateTime now,
  }) {
    // Dart's % is never negative, so this is always 0..6.
    final int daysAhead = (weekday - now.weekday) % 7;

    // DateTime(...) instead of Duration: Duration breaks across daylight
    // saving changes and can land on the wrong calendar day.
    DateTime candidate = DateTime(
      now.year,
      now.month,
      now.day + daysAhead,
      hour,
      minute,
    );

    if (!candidate.isAfter(now)) {
      candidate = DateTime(
        now.year,
        now.month,
        now.day + daysAhead + 7,
        hour,
        minute,
      );
    }

    return candidate;
  }
}
