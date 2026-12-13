import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/member_stats.dart';

void main() {
  const MemberStats base = MemberStats(
    displayName: 'Danish',
    topStreak: 5,
    bestStreak: 9,
    weeklyPercent: 80,
    statsDate: '2026-12-12',
  );

  test('toMap contains exactly the five fields', () {
    final Map<String, dynamic> map = base.toMap();

    expect(map.keys.toSet(), <String>{
      'displayName',
      'topStreak',
      'bestStreak',
      'weeklyPercent',
      'statsDate',
    });
    expect(map['displayName'], 'Danish');
    expect(map['topStreak'], 5);
    expect(map['bestStreak'], 9);
    expect(map['weeklyPercent'], 80);
    expect(map['statsDate'], '2026-12-12');
  });

  test('the signature changes when any single field changes', () {
    const List<MemberStats> variants = <MemberStats>[
      MemberStats(
        displayName: 'Other',
        topStreak: 5,
        bestStreak: 9,
        weeklyPercent: 80,
        statsDate: '2026-12-12',
      ),
      MemberStats(
        displayName: 'Danish',
        topStreak: 6,
        bestStreak: 9,
        weeklyPercent: 80,
        statsDate: '2026-12-12',
      ),
      MemberStats(
        displayName: 'Danish',
        topStreak: 5,
        bestStreak: 10,
        weeklyPercent: 80,
        statsDate: '2026-12-12',
      ),
      MemberStats(
        displayName: 'Danish',
        topStreak: 5,
        bestStreak: 9,
        weeklyPercent: 90,
        statsDate: '2026-12-12',
      ),
      MemberStats(
        displayName: 'Danish',
        topStreak: 5,
        bestStreak: 9,
        weeklyPercent: 80,
        statsDate: '2026-12-13',
      ),
    ];

    for (final MemberStats variant in variants) {
      expect(variant.signature, isNot(base.signature));
    }
  });
}
