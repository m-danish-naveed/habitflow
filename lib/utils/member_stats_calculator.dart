import '../models/habit.dart';
import '../models/member_stats.dart';
import 'date_keys.dart';
import 'streak_calculator.dart';
import 'weekly_stats.dart';

/// Turns a user's habits into the small stats snapshot shared with circles.
class MemberStatsCalculator {
  const MemberStatsCalculator._();

  /// The security rule requires 2 to 50 characters, so an empty or very long
  /// name must never reach Firestore.
  static String sanitizeName(String name) {
    final String trimmed = name.trim();
    if (trimmed.length < 2) {
      return 'HabitFlow user';
    }
    if (trimmed.length > 50) {
      return trimmed.substring(0, 50);
    }
    return trimmed;
  }

  static MemberStats compute({
    required String displayName,
    required List<Habit> habits,
    required Map<String, Set<String>> completedByHabit,
    required DateTime today,
  }) {
    // Paused habits are not part of anyone's progress.
    final List<Habit> active = habits
        .where((habit) => habit.isActive)
        .toList();

    int topStreak = 0;
    int bestStreak = 0;

    // topStreak is the leaderboard's ranking value: the longest current run
    // among this user's active habits.
    for (final Habit habit in active) {
      final StreakResult streak = StreakCalculator.calculate(
        scheduledDays: habit.scheduledDays,
        completedDateKeys: completedByHabit[habit.id] ?? const <String>{},
        today: today,
      );

      if (streak.current > topStreak) {
        topStreak = streak.current;
      }
      if (streak.best > bestStreak) {
        bestStreak = streak.best;
      }
    }

    // Weekly completion of the active habits, as a whole percentage.
    final WeekSummary week = WeeklyStats.compute(
      habits: active,
      completedByHabit: completedByHabit,
      weekStart: DateKeys.startOfWeek(today),
      today: today,
    );
    final double? rate = week.rate;
    final int weeklyPercent = rate == null ? 0 : (rate * 100).round();

    return MemberStats(
      displayName: sanitizeName(displayName),
      topStreak: topStreak,
      bestStreak: bestStreak,
      weeklyPercent: weeklyPercent,
      statsDate: DateKeys.fromDate(today),
    );
  }
}
