import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/providers/completion_provider.dart';
import 'package:habitflow/services/completion_service.dart';

/// Stand-in service: no Firestore needed.
class FakeCompletionService implements CompletionService {
  final Map<String, StreamController<Set<String>>> controllers =
      <String, StreamController<Set<String>>>{};
  final Map<String, int> subscribeCount = <String, int>{};
  final List<String> marked = <String>[];
  final List<String> unmarked = <String>[];

  bool shouldFail = false;

  StreamController<Set<String>> controllerFor(String habitId) {
    return controllers.putIfAbsent(
      habitId,
      () => StreamController<Set<String>>.broadcast(),
    );
  }

  @override
  Stream<Set<String>> completedDatesStream(
    String uid,
    String habitId,
    String fromKey,
  ) {
    subscribeCount[habitId] = (subscribeCount[habitId] ?? 0) + 1;
    return controllerFor(habitId).stream;
  }

  @override
  Future<void> markCompleted(
    String uid,
    String habitId,
    String dateKey,
  ) async {
    if (shouldFail) {
      throw const CompletionFailure('fail');
    }
    marked.add('$habitId|$dateKey');
  }

  @override
  Future<void> unmarkCompleted(
    String uid,
    String habitId,
    String dateKey,
  ) async {
    if (shouldFail) {
      throw const CompletionFailure('fail');
    }
    unmarked.add('$habitId|$dateKey');
  }
}

void main() {
  const List<int> everyDay = <int>[1, 2, 3, 4, 5, 6, 7];

  late FakeCompletionService fake;
  late CompletionProvider provider;

  Habit makeHabit(String id, {List<int> days = everyDay}) {
    return Habit(
      id: id,
      title: 'Habit $id',
      category: 'Study',
      description: '',
      scheduledDays: days,
      reminderTime: null,
      isActive: true,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  setUp(() {
    fake = FakeCompletionService();
    provider = CompletionProvider(
      fake,
      clock: () => DateTime(2026, 12, 12),
    );
  });

  tearDown(() async {
    provider.dispose();
    for (final StreamController<Set<String>> controller
        in fake.controllers.values) {
      await controller.close();
    }
  });

  group('CompletionProvider.cutoffKeyFor', () {
    test('returns the first key of the 90 day window', () {
      expect(
        CompletionProvider.cutoffKeyFor(DateTime(2026, 12, 12)),
        '2026-09-14',
      );
    });
  });

  group('CompletionProvider.updateHabits', () {
    test('subscribes once per habit and loads both', () async {
      final Habit h1 = makeHabit('h1');
      final Habit h2 = makeHabit('h2');

      provider.updateHabits('u1', <Habit>[h1, h2]);

      expect(fake.subscribeCount['h1'], 1);
      expect(fake.subscribeCount['h2'], 1);
      expect(provider.isLoading, isTrue);

      fake.controllerFor('h1').add(<String>{'2026-12-12'});
      await Future<void>.delayed(Duration.zero);
      expect(provider.isLoading, isTrue);

      fake.controllerFor('h2').add(<String>{});
      await Future<void>.delayed(Duration.zero);
      expect(provider.isLoading, isFalse);
    });

    test('exposes emitted keys', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);

      fake.controllerFor('h1').add(<String>{'2026-12-12'});
      await Future<void>.delayed(Duration.zero);

      expect(provider.keysFor('h1'), <String>{'2026-12-12'});
      expect(provider.isCompleted('h1', DateTime(2026, 12, 12)), isTrue);
    });

    test('same habits are not subscribed again', () async {
      final Habit h1 = makeHabit('h1');

      provider.updateHabits('u1', <Habit>[h1]);
      provider.updateHabits('u1', <Habit>[h1]);

      expect(fake.subscribeCount['h1'], 1);
    });

    test('removing a habit cancels its subscription and clears its data', () async {
      final Habit h1 = makeHabit('h1');
      final Habit h2 = makeHabit('h2');

      provider.updateHabits('u1', <Habit>[h1, h2]);
      fake.controllerFor('h2').add(<String>{'2026-12-12'});
      await Future<void>.delayed(Duration.zero);

      provider.updateHabits('u1', <Habit>[h1]);

      expect(fake.controllerFor('h2').hasListener, isFalse);
      expect(provider.keysFor('h2'), isEmpty);
    });

    test('a new uid clears data and subscribes again', () async {
      final Habit h1 = makeHabit('h1');

      provider.updateHabits('u1', <Habit>[h1]);
      fake.controllerFor('h1').add(<String>{'2026-12-12'});
      await Future<void>.delayed(Duration.zero);
      expect(provider.keysFor('h1'), isNotEmpty);

      provider.updateHabits('u2', <Habit>[h1]);

      expect(provider.keysFor('h1'), isEmpty);
      expect(fake.subscribeCount['h1'], 2);
    });

    test('a null uid clears everything', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);
      fake.controllerFor('h1').add(<String>{'2026-12-12'});
      await Future<void>.delayed(Duration.zero);

      provider.updateHabits(null, <Habit>[]);

      expect(provider.keysFor('h1'), isEmpty);
      expect(provider.isLoading, isFalse);
    });

    test('a stream error marks the habit loaded and sets errorMessage', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);

      fake.controllerFor('h1').addError(StateError('boom'));
      await Future<void>.delayed(Duration.zero);

      expect(
        provider.errorMessage,
        "Couldn't load your progress. Check your connection and try again.",
      );
      expect(provider.isLoading, isFalse);
    });
  });

  group('CompletionProvider.streakFor', () {
    test('counts a three day run', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);

      fake.controllerFor('h1').add(<String>{
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
      });
      await Future<void>.delayed(Duration.zero);

      final result = provider.streakFor(h1, DateTime(2026, 12, 12));

      expect(result.current, 3);
      expect(result.best, 3);
    });
  });

  group('CompletionProvider.toggle', () {
    test('marks a not-completed day', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);
      fake.controllerFor('h1').add(<String>{});
      await Future<void>.delayed(Duration.zero);

      final bool ok = await provider.toggle(h1, DateTime(2026, 12, 12));

      expect(ok, isTrue);
      expect(fake.marked, <String>['h1|2026-12-12']);
    });

    test('unmarks a completed day', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);
      fake.controllerFor('h1').add(<String>{'2026-12-12'});
      await Future<void>.delayed(Duration.zero);

      final bool ok = await provider.toggle(h1, DateTime(2026, 12, 12));

      expect(ok, isTrue);
      expect(fake.unmarked, <String>['h1|2026-12-12']);
    });

    test('failure returns false and sets actionError', () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);
      fake.shouldFail = true;

      final bool ok = await provider.toggle(h1, DateTime(2026, 12, 12));

      expect(ok, isFalse);
      expect(provider.actionError, 'fail');
    });

    test('with no user it returns false', () async {
      final Habit h1 = makeHabit('h1');

      expect(await provider.toggle(h1, DateTime(2026, 12, 12)), isFalse);
    });
  });

  group('CompletionProvider.streakIfCompleted', () {
    test('predicts the streak a tick will create without changing storage',
        () async {
      final Habit h1 = makeHabit('h1');
      provider.updateHabits('u1', <Habit>[h1]);
      fake.controllerFor('h1').add(<String>{
        '2026-12-10',
        '2026-12-11',
      });
      await Future<void>.delayed(Duration.zero);

      final result = provider.streakIfCompleted(
        h1,
        DateTime(2026, 12, 12),
      );

      expect(result.current, 3);
      // The stored set must be untouched.
      expect(provider.keysFor('h1').length, 2);
    });

    test('matches the normal streak on a non-scheduled day', () async {
      final Habit h1 = makeHabit('h1', days: const <int>[1]);
      provider.updateHabits('u1', <Habit>[h1]);
      fake.controllerFor('h1').add(<String>{'2026-12-07'});
      await Future<void>.delayed(Duration.zero);

      final normal = provider.streakFor(h1, DateTime(2026, 12, 12));
      final predicted = provider.streakIfCompleted(
        h1,
        DateTime(2026, 12, 12),
      );

      expect(predicted.current, normal.current);
      expect(predicted.best, normal.best);
    });
  });
}
