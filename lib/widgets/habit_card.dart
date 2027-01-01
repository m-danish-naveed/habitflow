import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../utils/schedule_label.dart';
import 'app_card.dart';

/// One habit row: tick on the left, title, quiet meta line and a streak.
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    this.onTap,
    this.isCompleted = false,
    this.onToggle,
    this.currentStreak = 0,
    this.dimmed = false,
  });

  final Habit habit;
  final VoidCallback? onTap;

  /// Whether this habit is ticked for the day being shown.
  final bool isCompleted;

  /// When set, a tick button is shown on the left.
  final VoidCallback? onToggle;

  /// Days in the current streak, hidden when zero.
  final int currentStreak;

  /// Muted look for habits that are not scheduled today.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color categoryColor = AppColors.categoryColor(habit.category);
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    final Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (onToggle != null) ...[
          _TickButton(
            title: habit.title,
            categoryColor: categoryColor,
            isCompleted: isCompleted,
            onToggle: onToggle!,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                habit.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: isCompleted ? tokens.inkMuted : tokens.ink,
                  decoration: isCompleted
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 8,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: categoryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        habit.category,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    ScheduleLabel.describe(habit.scheduledDays),
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.inkMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  if (currentStreak > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 14,
                          color: tokens.streak,
                        ),
                        const SizedBox(width: 2),
                        AnimatedSwitcher(
                          duration: reducedMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            '$currentStreak',
                            key: ValueKey<int>(currentStreak),
                            style: textTheme.labelSmall?.copyWith(
                              color: tokens.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: onTap,
      child: dimmed ? Opacity(opacity: 0.6, child: row) : row,
    );
  }
}

class _TickButton extends StatelessWidget {
  const _TickButton({
    required this.title,
    required this.categoryColor,
    required this.isCompleted,
    required this.onToggle,
  });

  final String title;
  final Color categoryColor;
  final bool isCompleted;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      label: isCompleted ? 'Mark $title as not done' : 'Mark $title as done',
      child: InkWell(
        key: const ValueKey<String>('tick-button'),
        customBorder: const CircleBorder(),
        onTap: onToggle,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey<bool>(isCompleted),
              tween: Tween<double>(begin: isCompleted ? 0.82 : 1, end: 1),
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) {
                return Transform.scale(scale: scale, child: child);
              },
              child: AnimatedContainer(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted ? categoryColor : Colors.transparent,
                  border: Border.all(color: categoryColor, width: 2),
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: reducedMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    child: isCompleted
                        ? Icon(
                            Icons.check_rounded,
                            key: const ValueKey<String>('checked'),
                            color: LightPalette.surface,
                            size: 22,
                          )
                        : const SizedBox.shrink(
                            key: ValueKey<String>('unchecked'),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
