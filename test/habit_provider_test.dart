import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/providers/habit_provider.dart';
import 'package:habitflow/services/habit_service.dart';

/// Stand-in service: no Firestore needed.
class FakeHabitService implements HabitService {
  final StreamController<List<Habit>> controller =
      StreamController<List<Habit>>.broadcast();

  bool shouldFail = false;

  @override
  Stream<List<Habit>> habitsStream(String uid) => controller.stream;

  @override
  Future<String> addHabit(String uid, Habit habit) async {
    if (shouldFail) {
      throw const HabitFailure('fail');
    }
    return 'new-id';
  }

  @override
  Future<void> updateHabit(String uid, Habit habit) async {
    if (shouldFail) {
      throw const HabitFailure('fail');
    }
  }

  @override
  Future<void> deleteHabit(String uid, String habitId) async {
    if (shouldFail) {
      throw const HabitFailure('fail');
    }
  }
}

void main() {
  late FakeHabitService fake;
  late HabitProvider provider;

  setUp(() {
    fake = FakeHabitService();
    provider = HabitProvider(fake);
  });

  tearDown(() async {
    provider.dispose();
    await fake.controller.close();
  });

  Habit sampleHabit() => Habit(
    id: 'habit-1',
    title: 'Read',
    category: 'Study',
    description: '',
    scheduledDays: const <int>[1],
    reminderTime: null,
    isActive: true,
    createdAt: DateTime(2026, 1, 1),
  );

  group('HabitProvider.updateUser', () {
    test('isLoading turns true, then false after the first list', () async {
      provider.updateUser('uid-1');
      expect(provider.isLoading, isTrue);

      fake.controller.add(<Habit>[sampleHabit()]);
      await pumpEventQueue();

      expect(provider.isLoading, isFalse);
      expect(provider.habits.length, 1);
      expect(provider.habits.first.title, 'Read');
    });

    test('logging out clears the habits', () async {
      provider.updateUser('uid-1');
      fake.controller.add(<Habit>[sampleHabit()]);
      await pumpEventQueue();
      expect(provider.habits, isNotEmpty);

      provider.updateUser(null);

      expect(provider.habits, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('a stream error sets errorMessage and stops loading', () async {
      provider.updateUser('uid-1');

      fake.controller.addError(StateError('boom'));
      await pumpEventQueue();

      expect(
        provider.errorMessage,
        "Couldn't load your habits. Check your connection and try again.",
      );
      expect(provider.isLoading, isFalse);
    });
  });

  group('HabitProvider.addHabit', () {
    test('success returns true and isSaving ends false', () async {
      provider.updateUser('uid-1');

      final bool ok = await provider.addHabit(sampleHabit());

      expect(ok, isTrue);
      expect(provider.isSaving, isFalse);
      expect(provider.actionError, isNull);
    });

    test('failure returns false and sets actionError', () async {
      provider.updateUser('uid-1');
      fake.shouldFail = true;

      final bool ok = await provider.addHabit(sampleHabit());

      expect(ok, isFalse);
      expect(provider.actionError, 'fail');
      expect(provider.isSaving, isFalse);
    });

    test('with no user it returns false', () async {
      expect(await provider.addHabit(sampleHabit()), isFalse);
    });
  });
}
