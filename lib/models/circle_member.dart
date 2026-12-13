import 'package:cloud_firestore/cloud_firestore.dart';

/// A member snapshot inside circles/{circleId}/members/{uid}.
class CircleMember {
  const CircleMember({
    required this.uid,
    required this.displayName,
    required this.topStreak,
    required this.bestStreak,
    required this.weeklyPercent,
    required this.statsDate,
    required this.joinedAt,
    required this.updatedAt,
  });

  /// The member's user id, which is also the document ID.
  final String uid;
  final String displayName;
  final int topStreak;
  final int bestStreak;
  final int weeklyPercent;
  final String statsDate;
  final DateTime joinedAt;
  final DateTime updatedAt;

  factory CircleMember.fromMap(String uid, Map<String, dynamic> map) {
    final dynamic rawJoinedAt = map['joinedAt'];
    final dynamic rawUpdatedAt = map['updatedAt'];

    return CircleMember(
      uid: uid,
      displayName: map['displayName'] as String? ?? 'Member',
      topStreak: (map['topStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (map['bestStreak'] as num?)?.toInt() ?? 0,
      weeklyPercent: (map['weeklyPercent'] as num?)?.toInt() ?? 0,
      statsDate: map['statsDate'] as String? ?? '',
      joinedAt: rawJoinedAt is Timestamp
          ? rawJoinedAt.toDate()
          : DateTime.now(),
      updatedAt: rawUpdatedAt is Timestamp
          ? rawUpdatedAt.toDate()
          : DateTime.now(),
    );
  }
}
