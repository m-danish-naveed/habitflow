import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/circle_member.dart';
import 'package:habitflow/utils/leaderboard.dart';
import 'package:habitflow/widgets/leaderboard_tile.dart';
import 'package:habitflow/widgets/podium.dart';

void main() {
  CircleMember member(String uid, String name) => CircleMember(
    uid: uid,
    displayName: name,
    topStreak: 5,
    bestStreak: 5,
    weeklyPercent: 50,
    statsDate: '2026-12-12',
    joinedAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 12),
  );

  RankedMember entry(
    String uid,
    String name,
    int rank, {
    bool stale = false,
  }) {
    return RankedMember(
      member: member(uid, name),
      rank: rank,
      isStale: stale,
    );
  }

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: child),
    );
  }

  group('Podium', () {
    testWidgets('shows all three names', (tester) async {
      await tester.pumpWidget(
        wrap(
          Podium(
            top: <RankedMember>[
              entry('a', 'Ana', 1),
              entry('b', 'Ben', 2),
              entry('c', 'Cy', 3),
            ],
            myUid: 'a',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Ben'), findsOneWidget);
      expect(find.text('Cy'), findsOneWidget);
    });

    testWidgets('a single entry does not crash', (tester) async {
      await tester.pumpWidget(
        wrap(
          Podium(
            top: <RankedMember>[entry('a', 'Ana', 1)],
            myUid: null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsOneWidget);
    });

    testWidgets('tied first places share the pedestal height', (tester) async {
      await tester.pumpWidget(
        wrap(
          Podium(
            top: <RankedMember>[
              entry('a', 'Ana', 1),
              entry('b', 'Ben', 1),
              entry('c', 'Cy', 3),
            ],
            myUid: null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Size first = tester.getSize(
        find.byKey(const ValueKey<String>('pedestal-a')),
      );
      final Size second = tester.getSize(
        find.byKey(const ValueKey<String>('pedestal-b')),
      );
      final Size third = tester.getSize(
        find.byKey(const ValueKey<String>('pedestal-c')),
      );

      expect(first.height, second.height);
      expect(third.height, lessThan(first.height));
    });
  });

  group('LeaderboardTile', () {
    testWidgets('the You chip only shows for me', (tester) async {
      await tester.pumpWidget(
        wrap(LeaderboardTile(entry: entry('a', 'Ana', 1), isMe: false)),
      );
      expect(find.text('You'), findsNothing);

      await tester.pumpWidget(
        wrap(LeaderboardTile(entry: entry('a', 'Ana', 1), isMe: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('You'), findsOneWidget);
    });

    testWidgets('a stale entry says so', (tester) async {
      await tester.pumpWidget(
        wrap(
          LeaderboardTile(
            entry: entry('a', 'Ana', 1, stale: true),
            isMe: false,
          ),
        ),
      );

      expect(find.text('Not updated recently'), findsOneWidget);
    });
  });
}
