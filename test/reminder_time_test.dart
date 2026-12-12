import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/reminder_time.dart';

void main() {
  group('ReminderTime.format', () {
    test('pads hour and minute with zeros', () {
      expect(ReminderTime.format(7, 5), '07:05');
    });

    test('keeps two digit values as they are', () {
      expect(ReminderTime.format(23, 59), '23:59');
    });
  });

  group('ReminderTime.parse', () {
    test('parses a valid HH:mm string', () {
      final ({int hour, int minute})? time = ReminderTime.parse('07:05');

      expect(time, isNotNull);
      expect(time!.hour, 7);
      expect(time.minute, 5);
    });

    test('returns null for invalid input', () {
      expect(ReminderTime.parse(''), isNull);
      expect(ReminderTime.parse('25:00'), isNull);
      expect(ReminderTime.parse('abc'), isNull);
      expect(ReminderTime.parse(null), isNull);
    });
  });

  group('ReminderTime.display', () {
    test('null shows No reminder', () {
      expect(ReminderTime.display(null), 'No reminder');
    });

    test('formats a stored time in 12-hour style', () {
      // Newer ICU data uses a narrow no-break space before AM/PM, so
      // normalise the whitespace before comparing.
      final String text = ReminderTime.display(
        '07:05',
      ).replaceAll('\u202F', ' ').replaceAll('\u00A0', ' ');

      expect(text, '7:05 AM');
    });
  });
}
