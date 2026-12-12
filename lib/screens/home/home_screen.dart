// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/auth_provider.dart';
import '../../services/habit_service.dart';
import '../../theme/app_colors.dart';

/// Placeholder: replaced by the real dashboard in Phase 2/3.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Builds a throwaway habit for the temporary test panel.
  Habit _buildTestHabit(String category) {
    return Habit(
      id: '', // placeholder: addHabit lets Firestore create the id
      title: 'Test habit ${DateTime.now().second}',
      category: category,
      description: '',
      scheduledDays: const <int>[1, 3, 5],
      reminderTime: null,
      isActive: true,
      createdAt: DateTime.now(), // placeholder: the service writes the real one
    );
  }

  /// Runs one service call and reports "Success" or the friendly failure.
  Future<void> _showResult(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    // Grab the messenger before awaiting so we never use a stale context.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(const SnackBar(content: Text('Success')));
    } on HabitFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Something went wrong. Please try again.')),
      );
    }
  }

  /// Renames the first habit in the list.
  Future<void> _renameFirst(
    BuildContext context,
    HabitService habitService,
    String uid,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final List<Habit> habits = await habitService.habitsStream(uid).first;
      if (habits.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('No habits yet')));
        return;
      }
      await habitService.updateHabit(
        uid,
        habits.first.copyWith(title: 'Renamed ${DateTime.now().second}'),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Success')));
    } on HabitFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Something went wrong. Please try again.')),
      );
    }
  }

  /// Deletes the first habit in the list.
  Future<void> _deleteFirst(
    BuildContext context,
    HabitService habitService,
    String uid,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final List<Habit> habits = await habitService.habitsStream(uid).first;
      if (habits.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('No habits yet')));
        return;
      }
      await habitService.deleteHabit(uid, habits.first.id);
      messenger.showSnackBar(const SnackBar(content: Text('Success')));
    } on HabitFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Something went wrong. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final User? user = context.watch<User?>();
    final HabitService habitService = context.read<HabitService>();

    // AuthGate normally guarantees a user; this guards the sign-out frame.
    if (user == null) {
      return const SizedBox.shrink();
    }

    final String uid = user.uid;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String displayName = user.displayName?.trim() ?? '';

    // Fall back to "there" so the greeting never reads "Hi, ".
    final String name = displayName.isEmpty ? 'there' : displayName;
    final String initial = name[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('HabitFlow'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  child: Text(
                    initial,
                    style: textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Hi, $name', style: textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  user.email ?? '',
                  style: textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Your habits will appear here soon',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                // TEMPORARY: remove in Step 5.
                // Calling the service from a screen is temporary; HabitProvider
                // replaces this in Step 4.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton(
                      onPressed: () => _showResult(
                        context,
                        () => habitService.addHabit(
                          uid,
                          _buildTestHabit('Study'),
                        ),
                      ),
                      child: const Text('Add test habit'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => _showResult(
                        context,
                        () => habitService.addHabit(
                          uid,
                          _buildTestHabit('Gaming'),
                        ),
                      ),
                      child: const Text('Add INVALID habit (category Gaming)'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () =>
                          _renameFirst(context, habitService, uid),
                      child: const Text('Rename first habit'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () =>
                          _deleteFirst(context, habitService, uid),
                      child: const Text('Delete first habit'),
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<List<Habit>>(
                      stream: habitService.habitsStream(uid),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Text('Could not load habits.');
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }

                        final List<Habit> habits = snapshot.data!;
                        if (habits.isEmpty) {
                          return const Text(
                            'No habits yet',
                            textAlign: TextAlign.center,
                          );
                        }

                        return ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 240),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: habits.length,
                            itemBuilder: (context, index) {
                              final Habit habit = habits[index];
                              return ListTile(
                                dense: true,
                                title: Text(habit.title),
                                subtitle: Text(habit.category),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
