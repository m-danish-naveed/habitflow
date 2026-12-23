import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../utils/category_icons.dart';

/// Choice chips for the four habit categories.
class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: HabitCategories.all.map((category) {
        final bool isSelected = category == selected;
        final Color categoryColor = AppColors.categoryColor(category);

        return ChoiceChip(
          avatar: Icon(
            CategoryIcons.of(category),
            size: 16,
            color: categoryColor,
          ),
          label: Text(category),
          labelStyle: textTheme.labelLarge?.copyWith(
            color: isSelected ? tokens.onPrimarySoft : tokens.ink,
          ),
          selected: isSelected,
          selectedColor: tokens.primarySoft,
          backgroundColor: tokens.surface,
          side: BorderSide(color: tokens.border),
          showCheckmark: false,
          onSelected: (_) => onChanged(category),
        );
      }).toList(),
    );
  }
}
