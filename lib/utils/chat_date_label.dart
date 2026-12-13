import 'package:intl/intl.dart';

import 'date_keys.dart';

/// Friendly labels for chat date chips and message times.
class ChatDateLabel {
  const ChatDateLabel._();

  static String label(DateTime date, DateTime now) {
    if (_sameDay(date, now)) {
      return 'Today';
    }
    if (DateKeys.daysBetween(now, date) == 1) {
      return 'Yesterday';
    }
    if (date.year == now.year) {
      return DateFormat('EEE, d MMM').format(date);
    }
    return DateFormat('d MMM yyyy').format(date);
  }

  static String time(DateTime date) => DateFormat.jm().format(date);

  static bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
