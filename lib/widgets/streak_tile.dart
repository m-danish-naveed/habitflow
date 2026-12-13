import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_colors.dart';
import '../utils/category_icons.dart';

/// One habit's current and best streak row.
class StreakTile extends StatelessWidget {
  const StreakTile({
    super.key,
    required this.habit,
    required this.current,
    required this.best,
    this.onTap,
  });

  final Habit habit;
  final int current;
  final int best;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final Color categoryColor = AppColors.categoryColor(habit.category);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: categoryColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          CategoryIcons.of(habit.category),
          size: 20,
          color: categoryColor,
        ),
      ),
      title: Text(
        habit.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        habit.category,
        style: textTheme.labelSmall?.copyWith(color: categoryColor),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: AppColors.categoryColor('Fitness'),
              ),
              const SizedBox(width: 2),
              Text(
                '$current',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Text(
            'Best $best',
            style: textTheme.bodySmall?.copyWith(color: subtitleColor),
          ),
        ],
      ),
    );
  }
}
