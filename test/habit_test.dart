import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';

void main() {
  final DateTime createdAt = DateTime(2026, 1, 5, 8, 30);

  Habit buildHabit() => Habit(
    id: 'habit-1',
    title: 'Read 10 pages',
    category: 'Study',
    description: 'Before bed',
    scheduledDays: const <int>[1, 3, 5],
    reminderTime: '20:30',
    isActive: true,
    createdAt: createdAt,
  );

  group('Habit.toMap', () {
    test('contains the six writable fields', () {
      final Map<String, dynamic> map = buildHabit().toMap();

      expect(map['title'], 'Read 10 pages');
      expect(map['category'], 'Study');
      expect(map['description'], 'Before bed');
      expect(map['scheduledDays'], <int>[1, 3, 5]);
      expect(map['reminderTime'], '20:30');
      expect(map['isActive'], true);
    });

    test('does not contain id or createdAt', () {
      final Map<String, dynamic> map = buildHabit().toMap();

      expect(map.containsKey('id'), isFalse);
      expect(map.containsKey('createdAt'), isFalse);
    });
  });

  group('Habit.fromMap', () {
    test('restores all values', () {
      final Habit habit = Habit.fromMap('habit-1', <String, dynamic>{
        'title': 'Read 10 pages',
        'category': 'Health',
        'description': 'Before bed',
        'scheduledDays': <dynamic>[1, 3, 5],
        'reminderTime': null,
        'isActive': false,
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(habit.id, 'habit-1');
      expect(habit.title, 'Read 10 pages');
      expect(habit.category, 'Health');
      expect(habit.description, 'Before bed');
      expect(habit.scheduledDays, <int>[1, 3, 5]);
      expect(habit.reminderTime, isNull);
      expect(habit.isActive, isFalse);
      expect(habit.createdAt, createdAt);
    });

    test('empty map uses the defaults and does not crash', () {
      final Habit habit = Habit.fromMap('habit-2', <String, dynamic>{});

      expect(habit.id, 'habit-2');
      expect(habit.title, '');
      expect(habit.category, HabitCategories.defaultCategory);
      expect(habit.description, '');
      expect(habit.scheduledDays, isEmpty);
      expect(habit.reminderTime, isNull);
      expect(habit.isActive, isTrue);
      expect(habit.createdAt, isA<DateTime>());
    });

    test('null createdAt does not crash', () {
      final Habit habit = Habit.fromMap('habit-3', <String, dynamic>{
        'title': 'Drink water',
        'createdAt': null,
      });

      expect(habit.createdAt, isA<DateTime>());
    });
  });

  group('Habit.copyWith', () {
    test('changes only the given fields', () {
      final Habit original = buildHabit();
      final Habit changed = original.copyWith(
        title: 'Walk 30 minutes',
        isActive: false,
      );

      expect(changed.title, 'Walk 30 minutes');
      expect(changed.isActive, isFalse);
      expect(changed.id, original.id);
      expect(changed.category, original.category);
      expect(changed.description, original.description);
      expect(changed.scheduledDays, original.scheduledDays);
      expect(changed.reminderTime, original.reminderTime);
      expect(changed.createdAt, original.createdAt);
    });
  });

  group('Habit.isScheduledOn', () {
    test('matches the habit weekdays', () {
      final Habit habit = buildHabit(); // Monday, Wednesday, Friday

      expect(habit.isScheduledOn(DateTime(2026, 12, 7)), isTrue); // Monday
      expect(habit.isScheduledOn(DateTime(2026, 12, 9)), isTrue); // Wednesday
      expect(habit.isScheduledOn(DateTime(2026, 12, 8)), isFalse); // Tuesday
    });
  });

  group('Habit.validateTitle', () {
    test('empty title is rejected', () {
      expect(Habit.validateTitle(''), 'Title is required');
      expect(Habit.validateTitle(null), 'Title is required');
    });

    test('spaces only is rejected', () {
      expect(Habit.validateTitle('   '), 'Title is required');
    });

    test('51 characters is rejected', () {
      expect(
        Habit.validateTitle('a' * 51),
        'Title must be 50 characters or fewer',
      );
    });

    test('valid title passes', () {
      expect(Habit.validateTitle('Drink water'), isNull);
    });
  });

  group('Habit.validateDays', () {
    test('empty list is rejected', () {
      expect(Habit.validateDays(<int>[]), 'Select at least one day');
    });

    test('valid list passes', () {
      expect(Habit.validateDays(<int>[1, 3]), isNull);
    });
  });
}
