import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/streak_calculator.dart';

void main() {
  // 2026-12-07 Monday, 12-08 Tuesday, 12-09 Wednesday,
  // 12-11 Friday, 12-12 Saturday.
  const List<int> monWedFri = <int>[1, 3, 5];
  const List<int> everyDay = <int>[1, 2, 3, 4, 5, 6, 7];

  StreakResult calculate({
    List<int> scheduledDays = monWedFri,
    required Set<String> completed,
    required DateTime today,
  }) {
    return StreakCalculator.calculate(
      scheduledDays: scheduledDays,
      completedDateKeys: completed,
      today: today,
    );
  }

  group('StreakCalculator basics', () {
    test('no completions gives zero', () {
      final StreakResult result = calculate(
        completed: <String>{},
        today: DateTime(2026, 12, 11),
      );

      expect(result.current, 0);
      expect(result.best, 0);
    });

    test('an empty schedule gives zero', () {
      final StreakResult result = calculate(
        scheduledDays: <int>[],
        completed: <String>{'2026-12-07'},
        today: DateTime(2026, 12, 11),
      );

      expect(result.current, 0);
      expect(result.best, 0);
    });
  });

  group('StreakCalculator forward walk', () {
    test('three completed scheduled days in a row', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-07', '2026-12-09', '2026-12-11'},
        today: DateTime(2026, 12, 11),
      );

      expect(result.current, 3);
      expect(result.best, 3);
    });

    test('an unscheduled day does not break the streak', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-07', '2026-12-09', '2026-12-11'},
        today: DateTime(2026, 12, 12), // Saturday, not scheduled
      );

      expect(result.current, 3);
      expect(result.best, 3);
    });

    test('a missed Wednesday breaks the earlier run', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-07', '2026-12-11'},
        today: DateTime(2026, 12, 11),
      );

      expect(result.current, 1);
      expect(result.best, 1);
    });

    test('today still in progress does not break the streak', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-07'},
        today: DateTime(2026, 12, 9), // Wednesday, not done yet
      );

      expect(result.current, 1);
      expect(result.best, 1);
    });

    test('completing today extends the streak', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-07', '2026-12-09'},
        today: DateTime(2026, 12, 9),
      );

      expect(result.current, 2);
      expect(result.best, 2);
    });

    test('best can be larger than current', () {
      final StreakResult result = calculate(
        scheduledDays: everyDay,
        completed: <String>{
          '2026-12-01',
          '2026-12-02',
          '2026-12-03',
          '2026-12-04',
          '2026-12-05',
          '2026-12-07',
        },
        today: DateTime(2026, 12, 7), // 12-06 was missed
      );

      expect(result.current, 1);
      expect(result.best, 5);
    });

    test('crosses the year boundary', () {
      final StreakResult result = calculate(
        scheduledDays: everyDay,
        completed: <String>{
          '2026-12-30',
          '2026-12-31',
          '2027-01-01',
          '2027-01-02',
        },
        today: DateTime(2027, 1, 2),
      );

      expect(result.current, 4);
      expect(result.best, 4);
    });
  });

  group('StreakCalculator ignores irrelevant keys', () {
    test('a completion on a non-scheduled day counts for nothing', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-08'}, // Tuesday
        today: DateTime(2026, 12, 8),
      );

      expect(result.current, 0);
      expect(result.best, 0);
    });

    test('invalid and future keys are ignored', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-02-31', '2026-12-20'},
        today: DateTime(2026, 12, 11),
      );

      expect(result.current, 0);
      expect(result.best, 0);
    });

    test('a broken streak can recover to one', () {
      final StreakResult result = calculate(
        completed: <String>{'2026-12-07', '2026-12-11'},
        today: DateTime(2026, 12, 11),
      );

      expect(result.current, 1);
      expect(result.best, 1);
    });
  });
}
