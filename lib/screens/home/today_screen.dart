// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../providers/habit_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/habit_card.dart';
import '../habits/habit_form_screen.dart';

/// Today tab: greeting, summary and the habit list.
/// Phase 3 changes the list to today's scheduled habits with a tick button.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  String _greeting(DateTime now) {
    if (now.hour < 12) {
      return 'Good morning';
    }
    if (now.hour < 17) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final HabitProvider habitProvider = context.watch<HabitProvider>();
    final User? user = context.watch<User?>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final DateTime now = DateTime.now();

    final String displayName = user?.displayName?.trim() ?? '';
    final String firstName = displayName.isEmpty
        ? 'there'
        : displayName.split(' ').first;

    final int todayCount = habitProvider.habits
        .where((habit) => habit.isScheduledOn(now))
        .length;
    final String summary = todayCount == 0
        ? 'No habits scheduled today'
        : '$todayCount habits scheduled today';

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const HabitFormScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add habit'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              '${_greeting(now)}, $firstName',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('EEEE, d MMMM').format(now),
              style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
            ),
            const SizedBox(height: 16),
            Text(
              summary,
              style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
            ),
            const SizedBox(height: 24),
            Text(
              'My habits',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ..._buildContent(context, habitProvider),
          ],
        ),
      ),
    );
  }

  /// Loading, error, empty and list states for the habits section.
  List<Widget> _buildContent(
    BuildContext context,
    HabitProvider habitProvider,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    // Loading: three quiet grey placeholders instead of a spinner.
    if (habitProvider.isLoading && habitProvider.habits.isEmpty) {
      return List<Widget>.generate(3, (index) {
        return Container(
          height: 84,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
        );
      });
    }

    // The stream failed and there is nothing cached to show.
    if (habitProvider.errorMessage != null && habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: 16),
        Icon(Icons.cloud_off_rounded, size: 40, color: subtitleColor),
        const SizedBox(height: 12),
        Text(
          habitProvider.errorMessage!,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: habitProvider.retry,
          child: const Text('Try again'),
        ),
      ];
    }

    // Nothing yet.
    if (habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.add_task_rounded,
              color: AppColors.primary,
              size: 44,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'No habits yet',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Tap + to add your first habit',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
        ),
      ];
    }

    return habitProvider.habits.map<Widget>((habit) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: HabitCard(habit: habit),
      );
    }).toList();
  }
}
