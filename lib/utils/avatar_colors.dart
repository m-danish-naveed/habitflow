import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Stable, readable avatar colour and initial helpers.
abstract final class AvatarColors {
  /// Stable 32-bit FNV-1a hash of the trimmed, lowercased name.
  static int indexFor(String name, int count) {
    if (count <= 0) {
      return 0;
    }
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return 0;
    }

    int hash = 0x811C9DC5;
    for (final int rune in trimmed.toLowerCase().runes) {
      hash = (hash ^ rune) & 0xFFFFFFFF;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash % count;
  }

  static Color colorFor(String name) {
    return AvatarPalette.colors[indexFor(name, AvatarPalette.colors.length)];
  }

  /// First letter (or first emoji) of the name, uppercased.
  static String initial(String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return '?';
    }
    // Work with runes so surrogate pairs (emoji) do not split.
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }
}
