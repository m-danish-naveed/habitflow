import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/circle.dart';
import 'package:habitflow/models/circle_member.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/models/member_stats.dart';
import 'package:habitflow/providers/circle_stats_coordinator.dart';
import 'package:habitflow/services/circle_service.dart';

/// Small stand-in service: only updateMyStats is used here.
class FakeCircleService implements CircleService {
  final List<({String uid, List<String> circleIds, MemberStats stats})>
      statsUpdates =
      <({String uid, List<String> circleIds, MemberStats stats})>[];

  bool shouldFail = false;
  Completer<void>? gate;

  @override
  Future<void> updateMyStats({
    required String uid,
    required List<String> circleIds,
    required MemberStats stats,
  }) async {
    if (gate != null) {
      await gate!.future;
    }
    if (shouldFail) {
      throw const CircleFailure('fail');
    }
    statsUpdates.add(
      (uid: uid, circleIds: List<String>.from(circleIds), stats: stats),
    );
  }

  @override
  Stream<List<Circle>> myCirclesStream(String uid) =>
      throw UnimplementedError();

  @override
  Stream<List<CircleMember>> membersStream(String circleId) =>
      throw UnimplementedError();

  @override
  Future<String> createCircle({
    required String uid,
    required String name,
    required MemberStats stats,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> joinCircle({
    required String uid,
    required String code,
    required MemberStats stats,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> leaveCircle({
    required String uid,
    required Circle circle,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteCircle({
    required String uid,
    required Circle circle,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> removeMember({
    required String ownerUid,
    required Circle circle,
    required String memberUid,
  }) =>
      throw UnimplementedError();
}

void main() {
  late FakeCircleService fake;
  late CircleStatsCoordinator coordinator;
  DateTime now = DateTime(2026, 12, 12);

  Habit makeHabit(String id) => Habit(
    id: id,
    title: 'Habit $id',
    category: 'Study',
    description: '',
    scheduledDays: const <int>[1, 2, 3, 4, 5, 6, 7],
    reminderTime: null,
    isActive: true,
    createdAt: DateTime(2026, 11, 1),
  );

  setUp(() {
    fake = FakeCircleService();
    now = DateTime(2026, 12, 12);
    coordinator = CircleStatsCoordinator(fake, clock: () => now);
  });

  void onChanged({
    String? uid = 'u1',
    String displayName = 'Danish',
    List<Habit>? habits,
    Map<String, Set<String>>? completed,
    bool ready = true,
    List<String> circleIds = const <String>['C1'],
  }) {
    coordinator.onChanged(
      uid: uid,
      displayName: displayName,
      habits: habits ?? <Habit>[makeHabit('h1')],
      completedByHabit:
          completed ??
          <String, Set<String>>{
            'h1': <String>{'2026-12-12'},
          },
      ready: ready,
      circleIds: circleIds,
    );
  }

  group('CircleStatsCoordinator readiness', () {
    test('ready false writes nothing', () async {
      onChanged(ready: false);
      await coordinator.whenIdle();

      expect(fake.statsUpdates, isEmpty);
    });

    test('no circles writes nothing', () async {
      onChanged(circleIds: const <String>[]);
      await coordinator.whenIdle();

      expect(fake.statsUpdates, isEmpty);
    });

    test('currentStats is null when not ready', () {
      onChanged(ready: false);

      expect(coordinator.currentStats(), isNull);
    });

    test('currentStats has the computed top streak', () {
      onChanged();

      expect(coordinator.currentStats()?.topStreak, 1);
    });
  });

  group('CircleStatsCoordinator syncing', () {
    test('writes the expected stats to the circle', () async {
      onChanged();
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 1);
      final update = fake.statsUpdates.single;
      expect(update.uid, 'u1');
      expect(update.circleIds, <String>['C1']);
      expect(update.stats.displayName, 'Danish');
      expect(update.stats.topStreak, 1);
      expect(update.stats.statsDate, '2026-12-12');
    });

    test('identical inputs do not write again', () async {
      onChanged();
      await coordinator.whenIdle();
      onChanged();
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 1);
    });

    test('a higher streak writes again', () async {
      onChanged();
      await coordinator.whenIdle();

      onChanged(
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-11', '2026-12-12'},
        },
      );
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 2);
      expect(fake.statsUpdates.last.stats.topStreak, 2);
    });

    test('a new circle writes again', () async {
      onChanged();
      await coordinator.whenIdle();

      onChanged(circleIds: const <String>['C1', 'C2']);
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 2);
      expect(fake.statsUpdates.last.circleIds, <String>['C1', 'C2']);
    });

    test('a changed display name writes again', () async {
      onChanged();
      await coordinator.whenIdle();

      onChanged(displayName: 'Sara');
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 2);
      expect(fake.statsUpdates.last.stats.displayName, 'Sara');
    });

    test('a failed write is retried on the next call', () async {
      fake.shouldFail = true;
      onChanged();
      await coordinator.whenIdle();
      expect(fake.statsUpdates, isEmpty);

      fake.shouldFail = false;
      onChanged();
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 1);
    });

    test('a new uid writes again', () async {
      onChanged();
      await coordinator.whenIdle();

      onChanged(uid: null, ready: false, circleIds: const <String>[]);
      await coordinator.whenIdle();
      onChanged(uid: 'u2');
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 2);
      expect(fake.statsUpdates.last.uid, 'u2');
    });

    test('refresh after a new day writes a new stats date', () async {
      onChanged();
      await coordinator.whenIdle();

      now = DateTime(2026, 12, 13);
      coordinator.refresh();
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 2);
      expect(fake.statsUpdates.last.stats.statsDate, '2026-12-13');
    });

    test('overlapping requests keep the first and the newest', () async {
      fake.gate = Completer<void>();

      onChanged();
      onChanged(
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-11', '2026-12-12'},
        },
      );
      onChanged(
        completed: <String, Set<String>>{
          'h1': <String>{'2026-12-10', '2026-12-11', '2026-12-12'},
        },
      );

      fake.gate!.complete();
      await coordinator.whenIdle();

      expect(fake.statsUpdates.length, 2);
      expect(fake.statsUpdates.first.stats.topStreak, 1);
      expect(fake.statsUpdates.last.stats.topStreak, 3);
    });
  });
}
