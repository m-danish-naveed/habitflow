/// The only data about a user that other circle members can see.
class MemberStats {
  const MemberStats({
    required this.displayName,
    required this.topStreak,
    required this.bestStreak,
    required this.weeklyPercent,
    required this.statsDate,
  });

  final String displayName;
  final int topStreak;
  final int bestStreak;

  /// 0 to 100.
  final int weeklyPercent;

  /// "yyyy-MM-dd" of the day these numbers were computed.
  final String statsDate;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'displayName': displayName,
      'topStreak': topStreak,
      'bestStreak': bestStreak,
      'weeklyPercent': weeklyPercent,
      'statsDate': statsDate,
    };
  }

  /// Used to detect whether anything changed before writing an update.
  String get signature =>
      '$displayName|$topStreak|$bestStreak|$weeklyPercent|$statsDate';
}
