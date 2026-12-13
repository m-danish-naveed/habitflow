import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/date_keys.dart';

void main() {
  group('DateKeys.fromDate', () {
    test('pads month and day with zeros', () {
      expect(DateKeys.fromDate(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });

  group('DateKeys.dateOnly', () {
    test('drops the time part', () {
      final DateTime date = DateKeys.dateOnly(DateTime(2026, 12, 12, 18, 45));

      expect(date, DateTime(2026, 12, 12));
    });
  });

  group('DateKeys.parse', () {
    test('accepts a real date', () {
      expect(DateKeys.parse('2026-12-12'), DateTime(2026, 12, 12));
    });

    test('rejects impossible or badly shaped keys', () {
      expect(DateKeys.parse('2026-02-31'), isNull);
      expect(DateKeys.parse('2026-13-01'), isNull);
      expect(DateKeys.parse('2026-1-1'), isNull);
      expect(DateKeys.parse(''), isNull);
      expect(DateKeys.parse('abc'), isNull);
    });
  });

  group('DateKeys.addDays', () {
    test('crosses the end of a year', () {
      expect(
        DateKeys.addDays(DateTime(2026, 12, 31), 1),
        DateTime(2027, 1, 1),
      );
    });

    test('goes backwards across a month end', () {
      expect(DateKeys.addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
    });
  });

  group('DateKeys.startOfWeek', () {
    test('a Saturday returns the Monday before it', () {
      expect(
        DateKeys.startOfWeek(DateTime(2026, 12, 12)),
        DateTime(2026, 12, 7),
      );
    });

    test('a Monday returns itself', () {
      expect(
        DateKeys.startOfWeek(DateTime(2026, 12, 7)),
        DateTime(2026, 12, 7),
      );
    });

    test('a Sunday returns the Monday of that same week', () {
      expect(
        DateKeys.startOfWeek(DateTime(2026, 12, 13)),
        DateTime(2026, 12, 7),
      );
    });

    test('crosses the year boundary', () {
      expect(
        DateKeys.startOfWeek(DateTime(2027, 1, 1)),
        DateTime(2026, 12, 28),
      );
    });

    test('the result has no time part', () {
      final DateTime start = DateKeys.startOfWeek(
        DateTime(2026, 12, 12, 21, 45),
      );

      expect(start.hour, 0);
      expect(start.minute, 0);
      expect(start.second, 0);
    });
  });

  group('DateKeys.daysBetween', () {
    test('counts forward across a year end', () {
      expect(
        DateKeys.daysBetween(
          DateTime(2027, 1, 1),
          DateTime(2026, 12, 31),
        ),
        1,
      );
    });

    test('the same day is zero', () {
      expect(
        DateKeys.daysBetween(
          DateTime(2026, 12, 12),
          DateTime(2026, 12, 12),
        ),
        0,
      );
    });

    test('counts backwards as negative', () {
      expect(
        DateKeys.daysBetween(
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 12),
        ),
        -2,
      );
    });

    test('daylight saving boundaries still count as one day', () {
      expect(
        DateKeys.daysBetween(
          DateTime(2026, 3, 29),
          DateTime(2026, 3, 28),
        ),
        1,
      );
      expect(
        DateKeys.daysBetween(
          DateTime(2026, 10, 25),
          DateTime(2026, 10, 24),
        ),
        1,
      );
    });
  });
}
