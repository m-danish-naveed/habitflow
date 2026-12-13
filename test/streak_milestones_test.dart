import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/streak_milestones.dart';

void main() {
  group('StreakMilestones.milestones', () {
    test('is sorted ascending and ends at 90', () {
      final List<int> values = StreakMilestones.milestones;
      for (int i = 1; i < values.length; i++) {
        expect(values[i], greaterThan(values[i - 1]));
      }
      expect(values.last, 90);
    });
  });

  group('StreakMilestones.isMilestone', () {
    test('true for real milestones', () {
      for (final int value in <int>[3, 7, 14, 30, 60, 90]) {
        expect(StreakMilestones.isMilestone(value), isTrue);
      }
    });

    test('false for everything else', () {
      for (final int value in <int>[0, 1, 2, 4, 8, 89, 100]) {
        expect(StreakMilestones.isMilestone(value), isFalse);
      }
    });
  });

  group('StreakMilestones.reachedBy', () {
    test('returns the new milestone only when one is crossed', () {
      expect(StreakMilestones.reachedBy(before: 2, after: 3), 3);
      expect(StreakMilestones.reachedBy(before: 3, after: 4), isNull);
      expect(StreakMilestones.reachedBy(before: 6, after: 7), 7);
      expect(StreakMilestones.reachedBy(before: 7, after: 7), isNull);
      expect(StreakMilestones.reachedBy(before: 0, after: 0), isNull);
      expect(StreakMilestones.reachedBy(before: 5, after: 3), isNull);
      expect(StreakMilestones.reachedBy(before: 29, after: 30), 30);
      expect(StreakMilestones.reachedBy(before: 89, after: 90), 90);
    });
  });

  group('StreakMilestones.message', () {
    test('contains the number and the habit title', () {
      final String message = StreakMilestones.message(7, 'Read 20 pages');

      expect(message, contains('7'));
      expect(message, contains('Read 20 pages'));
    });
  });
}
