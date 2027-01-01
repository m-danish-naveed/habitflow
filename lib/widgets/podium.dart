import 'package:flutter/material.dart';

import '../models/circle_member.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../utils/leaderboard.dart';
import 'user_avatar.dart';

/// The top three members on a calm pedestal, ordered second, first, third.
class Podium extends StatelessWidget {
  const Podium({super.key, required this.top, required this.myUid});

  /// The first three entries of the ranked leaderboard.
  final List<RankedMember> top;
  final String? myUid;

  @override
  Widget build(BuildContext context) {
    if (top.isEmpty) {
      return const SizedBox.shrink();
    }

    final List<RankedMember> ordered = <RankedMember>[];
    if (top.length > 1) {
      ordered.add(top[1]);
    }
    ordered.add(top[0]);
    if (top.length > 2) {
      ordered.add(top[2]);
    }

    if (ordered.length == 1) {
      final RankedMember only = ordered.first;
      return Center(
        child: SizedBox(
          width: 128,
          child: _PodiumColumn(
            entry: only,
            isMe: only.member.uid == myUid,
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final RankedMember entry in ordered)
          Expanded(
            child: _PodiumColumn(entry: entry, isMe: entry.member.uid == myUid),
          ),
      ],
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({required this.entry, required this.isMe});

  final RankedMember entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final CircleMember member = entry.member;

    // Ranks come from Leaderboard.rank, so tied members get equal heights.
    final int rank = entry.rank;
    final double pedestalHeight = rank == 1 ? 96 : (rank == 2 ? 72 : 56);
    final Color pedestalColor = rank == 1
        ? tokens.warning.withValues(alpha: 0.22)
        : tokens.surfaceMuted;
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);
    final double avatarSize = rank == 1 ? 56 : 44;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(name: member.displayName, size: avatarSize),
          const SizedBox(height: 6),
          Text(
            member.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: isMe ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          if (isMe) ...[
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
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
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 14,
                color: tokens.streak,
              ),
              const SizedBox(width: 2),
              Text(
                '${member.topStreak}',
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: pedestalHeight),
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Container(
                key: ValueKey<String>('pedestal-${member.uid}'),
                width: double.infinity,
                height: value,
                decoration: BoxDecoration(
                  color: pedestalColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: AppTheme.tabular(
                    textTheme.headlineMedium?.copyWith(color: tokens.ink) ??
                        const TextStyle(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
