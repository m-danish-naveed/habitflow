import 'package:flutter/material.dart';

/// Icons used for each habit category, shared by cards and forms.
class CategoryIcons {
  const CategoryIcons._();

  static IconData of(String category) => switch (category) {
    'Study' => Icons.menu_book_rounded,
    'Health' => Icons.favorite_rounded,
    'Fitness' => Icons.fitness_center_rounded,
    'Personal' => Icons.self_improvement_rounded,
    _ => Icons.star_rounded,
  };
}
