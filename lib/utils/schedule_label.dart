/// Plain-language summaries of a habit's weekly schedule.
abstract final class ScheduleLabel {
  static const List<String> _short = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _full = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Accepts any day numbers; only 1 (Mon) to 7 (Sun) are used.
  static String describe(List<int> days) {
    final Set<int> unique = days.where((int day) => day >= 1 && day <= 7).toSet();
    final List<int> sorted = unique.toList()..sort();

    if (sorted.isEmpty) {
      return 'No days';
    }
    if (sorted.length == 7) {
      return 'Every day';
    }
    if (sorted.length == 5 && sorted.every((int day) => day <= 5)) {
      return 'Weekdays';
    }
    if (sorted.length == 2 && sorted[0] == 6 && sorted[1] == 7) {
      return 'Weekends';
    }
    if (sorted.length == 6) {
      final int missing = List<int>.generate(7, (int i) => i + 1)
          .firstWhere((int day) => !unique.contains(day));
      return 'Every day except ${_full[missing - 1]}';
    }
    return sorted.map((int day) => _short[day - 1]).join(', ');
  }
}
