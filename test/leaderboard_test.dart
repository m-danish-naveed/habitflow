import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/circle_member.dart';
import 'package:habitflow/utils/leaderboard.dart';

void main() {
  final DateTime today = DateTime(2026, 12, 12);

  CircleMember makeMember({
    required String uid,
    String? displayName,
    int topStreak = 0,
    int weeklyPercent = 0,
    String statsDate = '2026-12-12',
  }) {
    return CircleMember(
      uid: uid,
      displayName: displayName ?? uid,
      topStreak: topStreak,
      bestStreak: topStreak,
      weeklyPercent: weeklyPercent,
      statsDate: statsDate,
      joinedAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 12),
    );
  }

  group('Leaderboard.rank', () {
    test('an empty list stays empty', () {
      expect(Leaderboard.rank(<CircleMember>[], today), isEmpty);
    });

    test('a single member is rank 1', () {
      final List<RankedMember> ranked = Leaderboard.rank(
        <CircleMember>[makeMember(uid: 'u1', topStreak: 4)],
        today,
      );

      expect(ranked.single.rank, 1);
    });

    test('sorts by top streak descending', () {
      final List<RankedMember> ranked = Leaderboard.rank(
        <CircleMember>[
          makeMember(uid: 'low', topStreak: 1),
          makeMember(uid: 'high', topStreak: 9),
          makeMember(uid: 'mid', topStreak: 5),
        ],
        today,
      );

      expect(
        ranked.map((entry) => entry.member.uid),
        <String>['high', 'mid', 'low'],
      );
      expect(ranked.map((entry) => entry.rank), <int>[1, 2, 3]);
    });

    test('equal top streak is broken by weekly percent', () {
      final List<RankedMember> ranked = Leaderboard.rank(
        <CircleMember>[
          makeMember(uid: 'a', topStreak: 5, weeklyPercent: 40),
          makeMember(uid: 'b', topStreak: 5, weeklyPercent: 90),
        ],
        today,
      );

      expect(ranked.first.member.uid, 'b');
      expect(ranked.last.member.uid, 'a');
    });

    test('a full tie shares the rank and the next is position + 1', () {
      final List<RankedMember> ranked = Leaderboard.rank(
        <CircleMember>[
          makeMember(uid: 'z', displayName: 'carol', topStreak: 4),
          makeMember(uid: 'b', displayName: 'Bob', topStreak: 5),
          makeMember(uid: 'a', displayName: 'alice', topStreak: 5),
        ],
        today,
      );

      expect(
        ranked.map((entry) => entry.member.displayName),
        <String>['alice', 'Bob', 'carol'],
      );
      expect(ranked.map((entry) => entry.rank), <int>[1, 1, 3]);
    });

    test('does not mutate the input list', () {
      final List<CircleMember> members = <CircleMember>[
        makeMember(uid: 'low', topStreak: 1),
        makeMember(uid: 'high', topStreak: 9),
      ];

      Leaderboard.rank(members, today);

      expect(members.first.uid, 'low');
      expect(members.last.uid, 'high');
    });
  });

  group('Leaderboard.isStale', () {
    test('today and yesterday are fresh', () {
      expect(Leaderboard.isStale('2026-12-12', today), isFalse);
      expect(Leaderboard.isStale('2026-12-11', today), isFalse);
    });

    test('older, empty or garbage dates are stale', () {
      expect(Leaderboard.isStale('2026-12-10', today), isTrue);
      expect(Leaderboard.isStale('', today), isTrue);
      expect(Leaderboard.isStale('garbage', today), isTrue);
    });

    test('a future date is not stale', () {
      expect(Leaderboard.isStale('2026-12-20', today), isFalse);
    });
  });
}
