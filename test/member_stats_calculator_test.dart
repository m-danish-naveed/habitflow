import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/models/member_stats.dart';
import 'package:habitflow/utils/member_stats_calculator.dart';

void main() {
  final DateTime today = DateTime(2026, 12, 12); // Saturday

  Habit makeHabit({
    required String id,
    List<int> days = const <int>[1, 2, 3, 4, 5, 6, 7],
    bool isActive = true,
  }) {
    return Habit(
      id: id,
      title: 'Habit $id',
      category: 'Study',
      description: '',
      scheduledDays: days,
      reminderTime: null,
      isActive: isActive,
      createdAt: DateTime(2026, 11, 1),
    );
  }

  MemberStats compute({
    List<Habit> habits = const <Habit>[],
    Map<String, Set<String>> completed = const <String, Set<String>>{},
    String displayName = 'Danish',
  }) {
    return MemberStatsCalculator.compute(
      displayName: displayName,
      habits: habits,
      completedByHabit: completed,
      today: today,
    );
  }

  group('MemberStatsCalculator basics', () {
    test('no habits gives zeros and today', () {
      final MemberStats stats = compute();

      expect(stats.topStreak, 0);
      expect(stats.bestStreak, 0);
      expect(stats.weeklyPercent, 0);
      expect(stats.statsDate, '2026-12-12');
    });

    test('one habit with a three day run', () {
      final MemberStats stats = compute(
        habits: <Habit>[makeHabit(id: 'h1')],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-10', '2026-12-11', '2026-12-12'},
        },
      );

      expect(stats.topStreak, 3);
      expect(stats.bestStreak, 3);
    });
  });

  group('MemberStatsCalculator streaks', () {
    test('topStreak is the largest current streak', () {
      final MemberStats stats = compute(
        habits: <Habit>[makeHabit(id: 'h1'), makeHabit(id: 'h2')],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-10', '2026-12-11', '2026-12-12'},
          'h2': <String>{
            '2026-12-08',
            '2026-12-09',
            '2026-12-10',
            '2026-12-11',
            '2026-12-12',
          },
        },
      );

      expect(stats.topStreak, 5);
      expect(stats.bestStreak, 5);
    });

    test('an inactive habit is ignored', () {
      final MemberStats stats = compute(
        habits: <Habit>[makeHabit(id: 'h1', isActive: false)],
        completed: <String, Set<String>>{
          'h1': <String>{
            '2026-12-01',
            '2026-12-02',
            '2026-12-03',
            '2026-12-04',
            '2026-12-05',
            '2026-12-12',
          },
        },
      );

      expect(stats.topStreak, 0);
      expect(stats.bestStreak, 0);
    });

    test('bestStreak is the maximum best across habits', () {
      final MemberStats stats = compute(
        habits: <Habit>[makeHabit(id: 'h1'), makeHabit(id: 'h2')],
        completed: <String, Set<String>>{
          'h1': <String>{
            '2026-12-01',
            '2026-12-02',
            '2026-12-03',
            '2026-12-04',
            '2026-12-05',
            '2026-12-12',
          },
          'h2': <String>{'2026-12-11', '2026-12-12'},
        },
      );

      expect(stats.topStreak, 2);
      expect(stats.bestStreak, 5);
    });
  });

  group('MemberStatsCalculator weekly percent', () {
    test('100 when every scheduled day so far is done', () {
      final MemberStats stats = compute(
        habits: <Habit>[makeHabit(id: 'h1')],
        completed: <String, Set<String>>{
          'h1': <String>{
            '2026-12-07',
            '2026-12-08',
            '2026-12-09',
            '2026-12-10',
            '2026-12-11',
            '2026-12-12',
          },
        },
      );

      expect(stats.weeklyPercent, 100);
    });

    test('33 and 67 for one and two of three days', () {
      const List<int> monWedFri = <int>[1, 3, 5];

      final MemberStats one = compute(
        habits: <Habit>[makeHabit(id: 'h1', days: monWedFri)],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-07'},
        },
      );
      final MemberStats two = compute(
        habits: <Habit>[makeHabit(id: 'h1', days: monWedFri)],
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-07', '2026-12-09'},
        },
      );

      expect(one.weeklyPercent, 33);
      expect(two.weeklyPercent, 67);
    });

    test('0 when nothing is scheduled this week', () {
      final MemberStats stats = compute(
        habits: <Habit>[
          makeHabit(id: 'h1', days: const <int>[7]), // Sunday only
        ],
      );

      expect(stats.weeklyPercent, 0);
    });
  });

  test('the display name is trimmed', () {
    final MemberStats stats = compute(displayName: '  Danish  ');

    expect(stats.displayName, 'Danish');
  });

  group('MemberStatsCalculator.sanitizeName', () {
    test('empty and one character become the fallback', () {
      expect(MemberStatsCalculator.sanitizeName(''), 'HabitFlow user');
      expect(MemberStatsCalculator.sanitizeName('A'), 'HabitFlow user');
    });

    test('trims a normal name', () {
      expect(MemberStatsCalculator.sanitizeName('  Sara  '), 'Sara');
    });

    test('cuts a very long name to 50 characters', () {
      final String longName = 'a' * 60;

      expect(MemberStatsCalculator.sanitizeName(longName).length, 50);
    });
  });
}
