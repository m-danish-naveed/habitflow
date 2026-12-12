import 'date_keys.dart';

/// Current and best streak lengths in days.
class StreakResult {
  const StreakResult(this.current, this.best);

  final int current;
  final int best;
}

/// Works out the current and best streak from date keys.
class StreakCalculator {
  const StreakCalculator._();

  static StreakResult calculate({
    required List<int> scheduledDays,
    required Set<String> completedDateKeys,
    required DateTime today,
  }) {
    // Nothing to measure without a schedule or without any completion.
    if (scheduledDays.isEmpty || completedDateKeys.isEmpty) {
      return const StreakResult(0, 0);
    }

    final DateTime todayDate = DateKeys.dateOnly(today);

    // Keep only real dates that are not in the future. A future key can
    // appear after a clock change and must not inflate the streak.
    final List<DateTime> validDates = <DateTime>[];
    for (final String key in completedDateKeys) {
      final DateTime? parsed = DateKeys.parse(key);
      if (parsed == null || parsed.isAfter(todayDate)) {
        continue;
      }
      validDates.add(parsed);
    }

    if (validDates.isEmpty) {
      return const StreakResult(0, 0);
    }

    // Start the walk at the first completed day.
    DateTime earliest = validDates.first;
    for (final DateTime date in validDates) {
      if (date.isBefore(earliest)) {
        earliest = date;
      }
    }

    final Set<String> completedKeys = validDates
        .map(DateKeys.fromDate)
        .toSet();

    int run = 0;
    int best = 0;
    DateTime day = earliest;

    // One forward pass from the first completion to today. Visiting each
    // calendar day once lets us track the running streak (current) and the
    // largest one seen (best) at the same time, with no separate loop.
    while (!day.isAfter(todayDate)) {
      // Unscheduled days are skipped: they neither add to nor break a run.
      if (scheduledDays.contains(day.weekday)) {
        if (completedKeys.contains(DateKeys.fromDate(day))) {
          run++;
          if (run > best) {
            best = run;
          }
        } else if (!_isSameDay(day, todayDate)) {
          // Today is still in progress, so missing it so far does not break
          // the streak. Any other missed scheduled day resets the run.
          run = 0;
        }
      }

      day = DateKeys.addDays(day, 1);
    }

    return StreakResult(run, best);
  }

  /// Both values are already at midnight, so the calendar parts are enough.
  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
