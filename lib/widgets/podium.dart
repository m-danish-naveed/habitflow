import 'package:flutter/material.dart';

import '../models/circle_member.dart';
import '../theme/app_colors.dart';
import '../utils/leaderboard.dart';

/// The top three members on a small podium.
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

    // Visual order: second, first, third. With one entry only that is shown.
    final List<RankedMember> ordered = <RankedMember>[];
    if (top.length > 1) {
      ordered.add(top[1]);
    }
    ordered.add(top[0]);
    if (top.length > 2) {
      ordered.add(top[2]);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final RankedMember entry in ordered)
          Expanded(
            child: _PodiumColumn(
              entry: entry,
              isMe: entry.member.uid == myUid,
            ),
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
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final CircleMember member = entry.member;

    // Ranks come from Leaderboard.rank, so tied members get equal heights.
    final int rank = entry.rank;
    final double pedestalHeight = rank == 1 ? 110 : (rank == 2 ? 86 : 64);
    final Color pedestalColor = rank == 1
        ? AppColors.warning
        : theme.colorScheme.primary.withValues(alpha: 0.2);
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (rank == 1)
            const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.warning,
              size: 22,
            )
          else
            const SizedBox(height: 22),
          const SizedBox(height: 4),
          CircleAvatar(
            radius: rank == 1 ? 30 : 24,
            backgroundColor: AppColors.primary,
            child: Text(
              member.displayName.isEmpty
                  ? '?'
                  : member.displayName[0].toUpperCase(),
              style: textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            member.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 14,
                color: AppColors.categoryColor('Fitness'),
              ),
              const SizedBox(width: 2),
              Text(
                '${member.topStreak}',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: pedestalHeight),
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 500),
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
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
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
