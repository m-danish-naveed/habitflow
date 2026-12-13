import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_colors.dart';
import '../utils/category_icons.dart';

/// One habit row on the dashboard.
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

  /// When set, a tick button is shown on the right.
  final VoidCallback? onToggle;

  /// Days in the current streak, hidden when zero.
  final int currentStreak;

  /// Muted look for habits that are not scheduled today.
  final bool dimmed;

  // 1 = Monday, the same numbering as Habit.scheduledDays.
  static const List<String> _dayInitials = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color categoryColor = AppColors.categoryColor(habit.category);
    final Color flameColor = AppColors.categoryColor('Fitness');
    final Color mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    final Widget content = Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Category badge.
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: categoryColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              CategoryIcons.of(habit.category),
              color: categoryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isCompleted ? mutedColor : null,
                    decoration: isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      habit.category,
                      style: textTheme.labelMedium?.copyWith(
                        color: categoryColor,
                      ),
                    ),
                    if (currentStreak > 0) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: flameColor,
                      ),
                      const SizedBox(width: 2),
                      AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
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
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                // scaleDown keeps all seven circles visible on narrow cards
                // instead of overflowing by a couple of pixels.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List<Widget>.generate(7, (index) {
                      final int day = index + 1;
                      final bool scheduled = habit.scheduledDays.contains(day);

                      return Container(
                        width: 22,
                        height: 22,
                        margin: EdgeInsets.only(right: index == 6 ? 0 : 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheduled
                              ? categoryColor
                              : Colors.grey.withValues(alpha: 0.25),
                        ),
                        child: Center(
                          child: Text(
                            _dayInitials[index],
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              color: scheduled ? Colors.white : Colors.grey,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (onToggle != null) ...[
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: isCompleted
                  ? 'Mark ${habit.title} as not done'
                  : 'Mark ${habit.title} as done',
              child: InkWell(
                key: const ValueKey<String>('tick-button'),
                customBorder: const CircleBorder(),
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted ? categoryColor : Colors.transparent,
                    border: Border.all(
                      color: isCompleted ? categoryColor : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: isCompleted
                          ? const Icon(
                              Icons.check_rounded,
                              key: ValueKey<String>('checked'),
                              color: Colors.white,
                            )
                          : const SizedBox.shrink(
                              key: ValueKey<String>('unchecked'),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: dimmed ? Opacity(opacity: 0.6, child: content) : content,
      ),
    );
  }
}
