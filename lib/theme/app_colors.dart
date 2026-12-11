import 'package:flutter/material.dart';

/// HabitFlow's fixed color palette.
/// All values are `static const`, so this class is never instantiated.
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFF6C5CE7); // indigo-violet
  static const Color secondary = Color(0xFF00B894); // mint green

  // Feedback / status
  static const Color success = Color(0xFF00B894);
  static const Color warning = Color(0xFFFDCB6E);
  static const Color error = Color(0xFFD63031);

  // Habit categories
  static const Color study = Color(0xFF0984E3); // blue
  static const Color health = Color(0xFF00B894); // green
  static const Color fitness = Color(0xFFFF9F43); // orange
  static const Color personal = Color(0xFFA29BFE); // purple

  // Light theme surfaces
  static const Color lightBackground = Color(0xFFF7F7FB);
  static const Color lightSurface = Colors.white;

  // Dark theme surfaces
  static const Color darkBackground = Color(0xFF12121A);
  static const Color darkSurface = Color(0xFF1E1E2A);

  /// Returns the color for a habit category name.
  /// Unknown categories fall back to the brand color.
  static Color categoryColor(String category) => switch (category) {
    'Study' => study,
    'Health' => health,
    'Fitness' => fitness,
    'Personal' => personal,
    _ => primary,
  };
}
