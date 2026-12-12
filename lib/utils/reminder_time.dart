import 'package:intl/intl.dart';

/// Helpers for the "HH:mm" reminder string stored in Firestore.
class ReminderTime {
  const ReminderTime._();

  /// 7, 5 -> "07:05"
  static String format(int hour, int minute) {
    final String h = hour.toString().padLeft(2, '0');
    final String m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// "07:05" -> (hour: 7, minute: 5); null when missing or invalid.
  static ({int hour, int minute})? parse(String? value) {
    if (value == null) {
      return null;
    }

    final List<String> parts = value.split(':');
    if (parts.length != 2) {
      return null;
    }

    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    return (hour: hour, minute: minute);
  }

  /// "07:05" -> "7:05 AM"; null -> "No reminder".
  static String display(String? value) {
    final ({int hour, int minute})? time = parse(value);
    if (time == null) {
      return 'No reminder';
    }

    // DateFormat needs a date object; the day is only a carrier for the time.
    final DateTime dummy = DateTime(2026, 1, 1, time.hour, time.minute);
    return DateFormat.jm().format(dummy);
  }
}
