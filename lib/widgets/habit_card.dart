import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_colors.dart';
import '../utils/category_icons.dart';

/// One habit row on the dashboard.
class HabitCard extends StatelessWidget {
  const HabitCard({super.key, required this.habit, this.onTap});

  final Habit habit;
  final VoidCallback? onTap;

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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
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
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      habit.category,
                      style: textTheme.labelMedium?.copyWith(
                        color: categoryColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: List<Widget>.generate(7, (index) {
                        final int day = index + 1;
                        final bool scheduled = habit.scheduledDays.contains(
                          day,
                        );

                        return Container(
                          width: 22,
                          height: 22,
                          margin: EdgeInsets.only(
                            right: index == 6 ? 0 : 4,
                          ),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
