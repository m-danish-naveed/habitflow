import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/circle_member.dart';

void main() {
  final DateTime joinedAt = DateTime(2026, 12, 1, 9);
  final DateTime updatedAt = DateTime(2026, 12, 12, 18);

  test('fromMap restores the stored values', () {
    final CircleMember member = CircleMember.fromMap('u1', <String, dynamic>{
      'displayName': 'Danish',
      'topStreak': 5,
      'bestStreak': 9,
      'weeklyPercent': 80,
      'statsDate': '2026-12-12',
      'joinedAt': Timestamp.fromDate(joinedAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    });

    expect(member.uid, 'u1');
    expect(member.displayName, 'Danish');
    expect(member.topStreak, 5);
    expect(member.bestStreak, 9);
    expect(member.weeklyPercent, 80);
    expect(member.statsDate, '2026-12-12');
    expect(member.joinedAt, joinedAt);
    expect(member.updatedAt, updatedAt);
  });

  test('an empty map gives defaults and does not crash', () {
    final CircleMember member = CircleMember.fromMap(
      'u2',
      <String, dynamic>{},
    );

    expect(member.uid, 'u2');
    expect(member.displayName, 'Member');
    expect(member.topStreak, 0);
    expect(member.bestStreak, 0);
    expect(member.weeklyPercent, 0);
    expect(member.statsDate, '');
    expect(member.joinedAt, isA<DateTime>());
    expect(member.updatedAt, isA<DateTime>());
  });

  test('doubles are read as ints', () {
    final CircleMember member = CircleMember.fromMap('u3', <String, dynamic>{
      'topStreak': 3.0,
      'bestStreak': 4.0,
      'weeklyPercent': 50.0,
    });

    expect(member.topStreak, 3);
    expect(member.bestStreak, 4);
    expect(member.weeklyPercent, 50);
  });
}
