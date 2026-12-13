/// Calendar-day helpers.
/// Pure Dart on purpose: intl can produce non-ASCII digits in some locales,
/// and these keys must always be plain ASCII.
class DateKeys {
  const DateKeys._();

  /// Drops the time part of [d].
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Returns a zero-padded "yyyy-MM-dd" key, built by hand.
  static String fromDate(DateTime d) {
    final String month = d.month.toString().padLeft(2, '0');
    final String day = d.day.toString().padLeft(2, '0');
    final String year = d.year.toString().padLeft(4, '0');
    return '$year-$month-$day';
  }

  /// Strict parse. Returns null unless the key is a real calendar date.
  static DateTime? parse(String key) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) {
      return null;
    }

    final int year = int.parse(key.substring(0, 4));
    final int month = int.parse(key.substring(5, 7));
    final int day = int.parse(key.substring(8, 10));
    final DateTime date = DateTime(year, month, day);

    // DateTime silently rolls impossible dates over (Feb 31 -> Mar 3),
    // so converting back must reproduce the exact key.
    if (fromDate(date) != key) {
      return null;
    }
    return date;
  }

  /// Adds calendar days.
  /// Never use d.add(Duration(days: n)) for calendar days: across a daylight
  /// saving change the wall clock shifts and the result can land on the
  /// wrong date.
  static DateTime addDays(DateTime d, int days) {
    return DateTime(d.year, d.month, d.day + days);
  }

  /// Monday of [d]'s week, as a date-only value.
  /// Monday-first weeks match DateTime.weekday numbering (1 = Monday), and
  /// DateTime(...) arithmetic is used instead of Duration so the result stays
  /// correct across daylight saving changes.
  static DateTime startOfWeek(DateTime d) {
    return DateTime(d.year, d.month, d.day - (d.weekday - 1));
  }

  /// Whole calendar days from [earlier] to [later].
  /// UTC is used so daylight saving changes can never produce an off-by-one.
  static int daysBetween(DateTime later, DateTime earlier) {
    final DateTime a = DateTime.utc(later.year, later.month, later.day);
    final DateTime b = DateTime.utc(earlier.year, earlier.month, earlier.day);
    return a.difference(b).inDays;
  }
}
