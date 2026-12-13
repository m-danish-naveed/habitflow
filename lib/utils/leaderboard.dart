import '../models/circle_member.dart';
import 'date_keys.dart';

/// A member with their competition rank and whether their numbers are old.
class RankedMember {
  const RankedMember({
    required this.member,
    required this.rank,
    required this.isStale,
  });

  final CircleMember member;
  final int rank;
  final bool isStale;
}

/// Orders circle members for the leaderboard.
class Leaderboard {
  const Leaderboard._();

  /// Stats are computed on each phone, so someone who has not opened the app
  /// for more than a day shows old numbers.
  static bool isStale(String statsDate, DateTime today) {
    final DateTime? parsed = DateKeys.parse(statsDate);
    if (parsed == null) {
      return true;
    }
    // A future date is not stale; a odd clock should not punish anyone.
    return DateKeys.daysBetween(today, parsed) > 1;
  }

  static List<RankedMember> rank(List<CircleMember> members, DateTime today) {
    // Copy first so the caller's list is never mutated.
    final List<CircleMember> sorted = List<CircleMember>.from(members)
      ..sort((a, b) {
        final int byTop = b.topStreak.compareTo(a.topStreak);
        if (byTop != 0) {
          return byTop;
        }

        final int byWeekly = b.weeklyPercent.compareTo(a.weeklyPercent);
        if (byWeekly != 0) {
          return byWeekly;
        }

        final int byName = a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
        if (byName != 0) {
          return byName;
        }

        return a.uid.compareTo(b.uid);
      });

    final List<RankedMember> ranked = <RankedMember>[];

    for (int i = 0; i < sorted.length; i++) {
      final CircleMember member = sorted[i];
      int rank = i + 1;

      // Competition ranking: equal topStreak AND weeklyPercent share a rank,
      // so 1, 1, 3 instead of 1, 2, 3.
      if (i > 0) {
        final CircleMember previous = sorted[i - 1];
        if (previous.topStreak == member.topStreak &&
            previous.weeklyPercent == member.weeklyPercent) {
          rank = ranked[i - 1].rank;
        }
      }

      ranked.add(
        RankedMember(
          member: member,
          rank: rank,
          isStale: isStale(member.statsDate, today),
        ),
      );
    }

    return ranked;
  }
}
