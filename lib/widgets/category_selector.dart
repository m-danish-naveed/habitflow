import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../theme/app_colors.dart';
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: HabitCategories.all.map((category) {
        final bool isSelected = category == selected;
        final Color color = AppColors.categoryColor(category);

        return ChoiceChip(
          avatar: Icon(
            CategoryIcons.of(category),
            size: 18,
            color: isSelected ? Colors.white : color,
          ),
          label: Text(category),
          labelStyle: isSelected ? const TextStyle(color: Colors.white) : null,
          selected: isSelected,
          selectedColor: color,
          onSelected: (_) => onChanged(category),
        );
      }).toList(),
    );
  }
}
