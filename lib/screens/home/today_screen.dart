// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:confetti/confetti.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/completion_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/profile_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_keys.dart';
import '../../utils/streak_milestones.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/habit_card.dart';
import '../../widgets/progress_ring.dart';
import '../habits/habit_form_screen.dart';

/// Today tab: progress, today's habits and habits for other days.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen>
    with WidgetsBindingObserver {
  DateTime _today = DateKeys.dateOnly(DateTime.now());
  late final ConfettiController _confetti;

  /// Milestones already celebrated today, so un-ticking and re-ticking does
  /// not replay the same celebration.
  final Set<String> _celebrated = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _confetti.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back after midnight while the app stayed open: move to the
    // new day so the checklist and streaks are correct.
    if (state == AppLifecycleState.resumed) {
      final DateTime today = DateKeys.dateOnly(DateTime.now());
      if (today != _today) {
        setState(() => _today = today);
      }
    }
  }

  String _greeting(DateTime now) {
    if (now.hour < 12) {
      return 'Good morning';
    }
    if (now.hour < 17) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  Future<void> _toggle(
    BuildContext context,
    CompletionProvider completion,
    Habit habit,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    // Work out the celebration from data already in memory so it plays at
    // once; the awaited write can take a long time when offline.
    final bool wasDone = completion.isCompleted(habit.id, _today);
    final int before = completion.streakFor(habit, _today).current;
    final int after = wasDone
        ? before
        : completion.streakIfCompleted(habit, _today).current;
    final int? milestone = wasDone
        ? null
        : StreakMilestones.reachedBy(before: before, after: after);
    final String celebrationKey =
        '${habit.id}|$milestone|${DateKeys.fromDate(_today)}';

    // Start the write but do not wait for it before celebrating.
    final Future<bool> future = completion.toggle(habit, _today);

    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    if (milestone != null && !_celebrated.contains(celebrationKey)) {
      _celebrated.add(celebrationKey);
      HapticFeedback.heavyImpact();
      if (!reducedMotion) {
        _confetti.play();
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            StreakMilestones.message(milestone, habit.title),
          ),
        ),
      );
    } else {
      HapticFeedback.lightImpact();
    }

    final bool ok = await future;
    if (!mounted) {
      return;
    }

    if (!ok) {
      // The tick failed, so allow the milestone to celebrate again later.
      _celebrated.remove(celebrationKey);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            completion.actionError ??
                'Something went wrong. Please try again.',
          ),
        ),
      );
      completion.clearActionError();
    }
  }

  /// Swipe confirmation. Always returns false: the Firestore stream removes
  /// the card. Returning true while the list updates could trigger the
  /// "A dismissed Dismissible widget is still part of the tree" error, and
  /// letting the stream remove it keeps a single source of truth.
  Future<bool> _confirmDismiss(BuildContext context, Habit habit) async {
    await confirmAndDeleteHabit(context, habit);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final HabitProvider habitProvider = context.watch<HabitProvider>();
    final CompletionProvider completion = context.watch<CompletionProvider>();
    final ProfileProvider profileProvider = context.watch<ProfileProvider>();
    final User? user = context.watch<User?>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    final String firstName = profileProvider.firstName(user);
    final String greetingName = firstName.isEmpty ? 'there' : firstName;

    final List<Habit> scheduled = habitProvider.habits
        .where((habit) => habit.isScheduledOn(_today))
        .toList();
    final List<Habit> others = habitProvider.habits
        .where((habit) => !habit.isScheduledOn(_today))
        .toList();
    final int done = scheduled
        .where((habit) => completion.isCompleted(habit.id, _today))
        .length;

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
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${_greeting(DateTime.now())}, $greetingName',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('EEEE, d MMMM').format(_today),
                  style: textTheme.bodyMedium?.copyWith(
                    color: subtitleColor,
                  ),
                ),
                ..._buildBody(
                  context,
                  habitProvider,
                  completion,
                  scheduled,
                  others,
                  done,
                ),
              ],
            ),
          ),
          // Falls from the top and never blocks touches.
          Align(
            alignment: Alignment.topCenter,
            child: IgnorePointer(
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 25,
                gravity: 0.05,
                shouldLoop: false,
                colors: const <Color>[
                  AppColors.primary,
                  AppColors.success,
                  AppColors.warning,
                  AppColors.study,
                  AppColors.health,
                  AppColors.fitness,
                  AppColors.personal,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Progress card, sections, and the habit-list loading/error/empty states.
  List<Widget> _buildBody(
    BuildContext context,
    HabitProvider habitProvider,
    CompletionProvider completion,
    List<Habit> scheduled,
    List<Habit> others,
    int done,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    // Same placeholder rows as before while the habit list loads.
    if (habitProvider.isLoading && habitProvider.habits.isEmpty) {
      return List<Widget>.generate(3, (index) {
        return Container(
          height: 84,
          margin: const EdgeInsets.only(top: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
        );
      });
    }

    // The habit stream failed and there is nothing cached to show.
    if (habitProvider.errorMessage != null && habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: 24),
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
        const SizedBox(height: 48),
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

    final List<Widget> children = <Widget>[const SizedBox(height: 20)];

    // Completion data still loading.
    if (completion.isLoading) {
      children.add(
        Container(
          height: 120,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      );
    } else {
      children.add(_progressCard(context, scheduled, done));
    }

    if (completion.errorMessage != null) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  completion.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: subtitleColor),
                ),
              ),
              TextButton(
                onPressed: completion.retry,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    children.add(const SizedBox(height: 24));
    children.add(
      Text(
        'Today',
        style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
    children.add(const SizedBox(height: 12));

    // One running index across both sections so the entrance stays staggered.
    int cardIndex = 0;

    for (final Habit habit in scheduled) {
      children.add(
        _habitRow(
          context,
          completion,
          habit,
          dimmed: false,
          index: cardIndex,
        ),
      );
      cardIndex++;
    }

    if (others.isNotEmpty) {
      children.add(const SizedBox(height: 16));
      children.add(
        Text(
          'Not scheduled today',
          style: textTheme.labelLarge?.copyWith(color: subtitleColor),
        ),
      );
      children.add(const SizedBox(height: 8));

      for (final Habit habit in others) {
        children.add(
          _habitRow(
            context,
            completion,
            habit,
            dimmed: true,
            index: cardIndex,
          ),
        );
        cardIndex++;
      }
    }

    return children;
  }

  Widget _progressCard(
    BuildContext context,
    List<Habit> scheduled,
    int done,
  ) {
    final ThemeData theme = Theme.of(context);
    final Color subtitleColor = theme.colorScheme.onSurfaceVariant;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: scheduled.isEmpty
            ? Row(
                children: [
                  Icon(
                    Icons.self_improvement_rounded,
                    size: 32,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Nothing scheduled today. Enjoy your rest day.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  ProgressRing(
                    progress: done / scheduled.length,
                    centerText: '$done/${scheduled.length}',
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$done of ${scheduled.length} habits done',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          done == scheduled.length
                              ? 'All done for today. Great work!'
                              : '${scheduled.length - done} to go',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _habitRow(
    BuildContext context,
    CompletionProvider completion,
    Habit habit, {
    required bool dimmed,
    required int index,
  }) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // The key keeps the animation state attached to the habit, so ticking,
      // editing or switching tabs does not replay the entrance, while a newly
      // added habit does animate in.
      child: FadeSlideIn(
        key: ValueKey<String>(habit.id),
        index: index,
        child: Dismissible(
          key: ValueKey<String>(habit.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDismiss(context, habit),
          background: Container(
            decoration: BoxDecoration(
              color: colors.error,
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: Icon(Icons.delete_rounded, color: colors.onError),
          ),
          child: HabitCard(
            habit: habit,
            dimmed: dimmed,
            isCompleted: completion.isCompleted(habit.id, _today),
            currentStreak: completion.streakFor(habit, _today).current,
            onToggle: dimmed
                ? null
                : () => _toggle(context, completion, habit),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HabitFormScreen(habit: habit),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
