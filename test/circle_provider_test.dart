import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/circle.dart';
import 'package:habitflow/models/circle_member.dart';
import 'package:habitflow/models/member_stats.dart';
import 'package:habitflow/providers/circle_provider.dart';
import 'package:habitflow/services/circle_service.dart';

/// Stand-in service: no Firestore needed.
class FakeCircleService implements CircleService {
  final StreamController<List<Circle>> circlesController =
      StreamController<List<Circle>>.broadcast();
  final Map<String, StreamController<List<CircleMember>>> memberControllers =
      <String, StreamController<List<CircleMember>>>{};

  bool shouldFail = false;
  Completer<void>? gate;

  int createCalls = 0;
  int joinCalls = 0;
  int leaveCalls = 0;
  int deleteCalls = 0;
  final List<String> removedMembers = <String>[];

  StreamController<List<CircleMember>> memberControllerFor(String circleId) {
    return memberControllers.putIfAbsent(
      circleId,
      () => StreamController<List<CircleMember>>.broadcast(),
    );
  }

  @override
  Stream<List<Circle>> myCirclesStream(String uid) => circlesController.stream;

  @override
  Stream<List<CircleMember>> membersStream(String circleId) {
    return memberControllerFor(circleId).stream;
  }

  @override
  Future<String> createCircle({
    required String uid,
    required String name,
    required MemberStats stats,
  }) async {
    createCalls++;
    if (gate != null) {
      await gate!.future;
    }
    if (shouldFail) {
      throw const CircleFailure('fail');
    }
    return 'NEW123';
  }

  @override
  Future<void> joinCircle({
    required String uid,
    required String code,
    required MemberStats stats,
  }) async {
    joinCalls++;
    if (shouldFail) {
      throw const CircleFailure('fail');
    }
  }

  @override
  Future<void> leaveCircle({
    required String uid,
    required Circle circle,
  }) async {
    leaveCalls++;
    if (shouldFail) {
      throw const CircleFailure('fail');
    }
  }

  @override
  Future<void> deleteCircle({
    required String uid,
    required Circle circle,
  }) async {
    deleteCalls++;
    if (shouldFail) {
      throw const CircleFailure('fail');
    }
  }

  @override
  Future<void> removeMember({
    required String ownerUid,
    required Circle circle,
    required String memberUid,
  }) async {
    if (shouldFail) {
      throw const CircleFailure('fail');
    }
    removedMembers.add('${circle.id}|$memberUid');
  }

  @override
  Future<void> updateMyStats({
    required String uid,
    required List<String> circleIds,
    required MemberStats stats,
  }) async {}
}

void main() {
  late FakeCircleService fake;
  late CircleProvider provider;

  const MemberStats stats = MemberStats(
    displayName: 'Danish',
    topStreak: 3,
    bestStreak: 5,
    weeklyPercent: 60,
    statsDate: '2026-12-12',
  );

  Circle makeCircle(
    String id, {
    String owner = 'u1',
    List<String>? members,
  }) {
    return Circle(
      id: id,
      name: 'Circle $id',
      ownerId: owner,
      memberIds: members ?? <String>[owner],
      createdAt: DateTime(2026, 12, 1),
    );
  }

  setUp(() {
    fake = FakeCircleService();
    provider = CircleProvider(fake);
  });

  tearDown(() async {
    provider.dispose();
    await fake.circlesController.close();
    for (final controller in fake.memberControllers.values) {
      await controller.close();
    }
  });

  group('CircleProvider.updateUser', () {
    test('loads circles, selects the first and subscribes to members',
        () async {
      provider.updateUser('u1');
      expect(provider.isLoading, isTrue);

      final Circle circle = makeCircle('C1');
      fake.circlesController.add(<Circle>[circle]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.isLoading, isFalse);
      expect(provider.selectedCircle?.id, 'C1');
      expect(fake.memberControllerFor('C1').hasListener, isTrue);
    });

    test('selectCircle switches the members subscription', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1'),
        makeCircle('C2'),
      ]);
      await Future<void>.delayed(Duration.zero);

      provider.selectCircle('C2');
      await Future<void>.delayed(Duration.zero);

      expect(fake.memberControllerFor('C1').hasListener, isFalse);
      expect(fake.memberControllerFor('C2').hasListener, isTrue);
    });

    test('logging out clears everything', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[makeCircle('C1')]);
      await Future<void>.delayed(Duration.zero);

      provider.updateUser(null);

      expect(provider.circles, isEmpty);
      expect(provider.selectedCircle, isNull);
      expect(provider.members, isEmpty);
      expect(provider.isLoading, isFalse);
    });

    test('a circles stream error sets errorMessage', () async {
      provider.updateUser('u1');
      fake.circlesController.addError(StateError('boom'));
      await Future<void>.delayed(Duration.zero);

      expect(
        provider.errorMessage,
        "Couldn't load your circles. Check your connection and try again.",
      );
      expect(provider.isLoading, isFalse);
    });

    test('a members stream error sets membersError', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[makeCircle('C1')]);
      await Future<void>.delayed(Duration.zero);

      fake.memberControllerFor('C1').addError(StateError('boom'));
      await Future<void>.delayed(Duration.zero);

      expect(
        provider.membersError,
        "Couldn't load the leaderboard. Check your connection and try again.",
      );
      expect(provider.membersLoading, isFalse);
    });
  });

  group('CircleProvider actions', () {
    test('createCircle success returns a code and selects it', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[makeCircle('C1')]);
      await Future<void>.delayed(Duration.zero);

      final String? code = await provider.createCircle('New', stats);

      expect(code, 'NEW123');
      expect(fake.createCalls, 1);
      expect(fake.memberControllerFor('NEW123').hasListener, isTrue);
    });

    test('createCircle failure returns null and sets actionError', () async {
      provider.updateUser('u1');
      fake.shouldFail = true;

      final String? code = await provider.createCircle('New', stats);

      expect(code, isNull);
      expect(provider.actionError, 'fail');
    });

    test('createCircle refuses more than five circles', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1'),
        makeCircle('C2'),
        makeCircle('C3'),
        makeCircle('C4'),
        makeCircle('C5'),
      ]);
      await Future<void>.delayed(Duration.zero);

      final String? code = await provider.createCircle('New', stats);

      expect(code, isNull);
      expect(
        provider.actionError,
        'You can be in up to 5 circles. Leave one to create another.',
      );
      expect(fake.createCalls, 0);
    });

    test('joinCircle returns true on success and false on failure', () async {
      provider.updateUser('u1');

      expect(await provider.joinCircle('ABC234', stats), isTrue);

      fake.shouldFail = true;
      expect(await provider.joinCircle('ABC234', stats), isFalse);
    });

    test('leaveSelected calls the service for a non-owner member', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1', owner: 'u2', members: <String>['u1', 'u2']),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(await provider.leaveSelected(), isTrue);
      expect(fake.leaveCalls, 1);
    });

    test('deleteSelected is refused for a non-owner', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1', owner: 'u2', members: <String>['u1', 'u2']),
      ]);
      await Future<void>.delayed(Duration.zero);

      final bool ok = await provider.deleteSelected();

      expect(ok, isFalse);
      expect(provider.actionError, 'Only the owner can delete this circle.');
      expect(fake.deleteCalls, 0);
    });

    test('the owner can remove a member', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1', owner: 'u1', members: <String>['u1', 'u2']),
      ]);
      await Future<void>.delayed(Duration.zero);

      final bool ok = await provider.removeMember('u2');

      expect(ok, isTrue);
      expect(fake.removedMembers, <String>['C1|u2']);
    });

    test('a non-owner cannot remove members', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1', owner: 'u2', members: <String>['u1', 'u2']),
      ]);
      await Future<void>.delayed(Duration.zero);

      final bool ok = await provider.removeMember('u2');

      expect(ok, isFalse);
      expect(provider.actionError, 'Only the owner can remove members.');
      expect(fake.removedMembers, isEmpty);
    });

    test('a failed removal returns false and sets actionError', () async {
      provider.updateUser('u1');
      fake.circlesController.add(<Circle>[
        makeCircle('C1', owner: 'u1', members: <String>['u1', 'u2']),
      ]);
      await Future<void>.delayed(Duration.zero);
      fake.shouldFail = true;

      final bool ok = await provider.removeMember('u2');

      expect(ok, isFalse);
      expect(provider.actionError, 'fail');
    });

    test('a second action while one is running is ignored', () async {
      provider.updateUser('u1');
      fake.gate = Completer<void>();

      final Future<String?> first = provider.createCircle('New', stats);
      final String? second = await provider.createCircle('Other', stats);

      expect(second, isNull);
      expect(fake.createCalls, 1);

      fake.gate!.complete();
      expect(await first, 'NEW123');
    });

    test('with no user the actions fail', () async {
      expect(await provider.createCircle('New', stats), isNull);
      expect(await provider.leaveSelected(), isFalse);
      expect(await provider.deleteSelected(), isFalse);
    });
  });
}
