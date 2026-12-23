import 'package:flutter/material.dart';

import '../models/circle_member.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../utils/leaderboard.dart';
import 'user_avatar.dart';

/// One plain leaderboard row, separated by hairlines in its parent list.
class LeaderboardTile extends StatelessWidget {
  const LeaderboardTile({super.key, required this.entry, required this.isMe});

  final RankedMember entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final CircleMember member = entry.member;

    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${entry.rank}',
              style: AppTheme.tabular(
                textTheme.labelLarge?.copyWith(color: tokens.inkMuted) ??
                    const TextStyle(),
              ),
            ),
          ),
          UserAvatar(name: member.displayName, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'You',
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.onPrimarySoft,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.isStale
                      ? 'Not updated recently'
                      : '${member.weeklyPercent}% this week',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.local_fire_department_rounded,
            size: 18,
            color: tokens.streak,
          ),
          const SizedBox(width: 3),
          Text(
            '${member.topStreak}',
            style: AppTheme.tabular(
              textTheme.titleMedium?.copyWith(color: tokens.ink) ??
                  const TextStyle(),
            ),
          ),
        ],
      ),
    );

    return entry.isStale ? Opacity(opacity: 0.6, child: row) : row;
  }
}
