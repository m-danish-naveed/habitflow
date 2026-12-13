import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/circle.dart';

void main() {
  final DateTime createdAt = DateTime(2026, 12, 1, 10, 30);

  Circle buildCircle({
    int members = 2,
    List<String> banned = const <String>[],
  }) => Circle(
    id: 'ABC234',
    name: 'Study buddies',
    ownerId: 'u1',
    memberIds: List<String>.generate(members, (i) => 'u${i + 1}'),
    createdAt: createdAt,
    bannedIds: banned,
  );

  group('Circle.toMap', () {
    test('contains exactly name, ownerId and memberIds', () {
      final Map<String, dynamic> map = buildCircle().toMap();

      expect(map.keys.toSet(), <String>{'name', 'ownerId', 'memberIds'});
      expect(map['name'], 'Study buddies');
      expect(map['ownerId'], 'u1');
      expect(map['memberIds'], <String>['u1', 'u2']);
    });
  });

  group('Circle.fromMap', () {
    test('restores values and converts a dynamic list', () {
      final Circle circle = Circle.fromMap('ABC234', <String, dynamic>{
        'name': 'Study buddies',
        'ownerId': 'u1',
        'memberIds': <dynamic>['u1', 'u2'],
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(circle.id, 'ABC234');
      expect(circle.name, 'Study buddies');
      expect(circle.ownerId, 'u1');
      expect(circle.memberIds, <String>['u1', 'u2']);
      expect(circle.createdAt, createdAt);
    });

    test('an empty map does not crash and uses defaults', () {
      final Circle circle = Circle.fromMap('XYZ789', <String, dynamic>{});

      expect(circle.name, '');
      expect(circle.ownerId, '');
      expect(circle.memberIds, isEmpty);
      expect(circle.createdAt, isA<DateTime>());
    });

    test('null createdAt does not crash', () {
      final Circle circle = Circle.fromMap('XYZ789', <String, dynamic>{
        'createdAt': null,
      });

      expect(circle.createdAt, isA<DateTime>());
    });

    test('restores bannedIds and defaults a missing list to empty', () {
      final Circle withBanned = Circle.fromMap('ABC234', <String, dynamic>{
        'bannedIds': <dynamic>['u9'],
      });
      final Circle withoutBanned = Circle.fromMap(
        'ABC234',
        <String, dynamic>{},
      );

      expect(withBanned.bannedIds, <String>['u9']);
      expect(withoutBanned.bannedIds, isEmpty);
    });
  });

  group('Circle membership', () {
    test('isMember and isOwner', () {
      final Circle circle = buildCircle();

      expect(circle.isMember('u1'), isTrue);
      expect(circle.isMember('u9'), isFalse);
      expect(circle.isOwner('u1'), isTrue);
      expect(circle.isOwner('u2'), isFalse);
      expect(circle.memberCount, 2);
    });

    test('isFull at 19 and 20 members', () {
      expect(buildCircle(members: 19).isFull, isFalse);
      expect(buildCircle(members: 20).isFull, isTrue);
    });

    test('isBanned', () {
      final Circle circle = buildCircle(banned: <String>['u9']);

      expect(circle.isBanned('u9'), isTrue);
      expect(circle.isBanned('u1'), isFalse);
    });
  });

  group('Circle.validateName', () {
    test('blank is rejected', () {
      expect(Circle.validateName('   '), 'Circle name is required');
      expect(Circle.validateName(null), 'Circle name is required');
    });

    test('one character is rejected', () {
      expect(
        Circle.validateName('a'),
        'Circle name must be at least 2 characters',
      );
    });

    test('30 characters is valid', () {
      expect(Circle.validateName('a' * 30), isNull);
    });

    test('31 characters is rejected', () {
      expect(
        Circle.validateName('a' * 31),
        'Circle name must be 30 characters or fewer',
      );
    });

    test('a normal name is valid', () {
      expect(Circle.validateName('Study buddies'), isNull);
    });
  });
}
