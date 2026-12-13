/// Streak lengths that trigger a celebration.
class StreakMilestones {
  const StreakMilestones._();

  /// Ends at 90 because only 90 days of completions are loaded, so a longer
  /// streak can never be detected. Starting at 3 lets a new user celebrate
  /// early.
  static const List<int> milestones = <int>[3, 7, 14, 30, 60, 90];

  static bool isMilestone(int streak) => milestones.contains(streak);

  /// The milestone [after] reaches beyond [before], or null when it does not.
  static int? reachedBy({required int before, required int after}) {
    if (after > before && isMilestone(after)) {
      return after;
    }
    return null;
  }

  static String message(int milestone, String habitTitle) {
    return '$milestone-day streak on "$habitTitle"! Keep it going.';
  }
}
