import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';

/// Asks before deleting. Returns true only when Delete is pressed.
Future<bool> confirmDeleteHabit(BuildContext context, String habitTitle) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final ColorScheme colors = Theme.of(dialogContext).colorScheme;

      return AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        title: const Text('Delete habit?'),
        content: Text(
          '"$habitTitle" and its history will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: colors.error),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );

  return confirmed ?? false;
}

/// Shared delete flow: confirm, delete through the provider, report result.
/// Returns true when the habit was actually deleted.
Future<bool> confirmAndDeleteHabit(BuildContext context, Habit habit) async {
  final bool confirmed = await confirmDeleteHabit(context, habit.title);
  if (!confirmed || !context.mounted) {
    return false;
  }

  final HabitProvider habitProvider = context.read<HabitProvider>();
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

  final bool deleted = await habitProvider.deleteHabit(habit.id);
  if (!context.mounted) {
    return false;
  }

  if (!deleted) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          habitProvider.actionError ??
              'Something went wrong. Please try again.',
        ),
      ),
    );
    return false;
  }

  messenger.showSnackBar(const SnackBar(content: Text('Habit deleted')));
  return true;
}
