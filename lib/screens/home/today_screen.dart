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
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_tokens.dart';
import '../../utils/date_keys.dart';
import '../../utils/streak_milestones.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/habit_card.dart';
import '../../widgets/illustrations.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../habits/habit_form_screen.dart';

/// Today tab: progress, today's habits and habits for other days.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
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

  void _openHabitForm() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const HabitFormScreen()));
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
          content: Text(StreakMilestones.message(milestone, habit.title)),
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
            completion.actionError ?? 'Something went wrong. Please try again.',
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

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
      backgroundColor: tokens.background,
      floatingActionButton: FloatingActionButton(
        onPressed: _openHabitForm,
        tooltip: 'Add habit',
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                Insets.screenH,
                Gap.x20,
                Insets.screenH,
                Insets.listBottom,
              ),
              children: [
                Text(
                  DateFormat('EEEE, d MMMM').format(_today),
                  style: textTheme.labelSmall?.copyWith(color: tokens.inkMuted),
                ),
                const SizedBox(height: Gap.x4),
                Text(
                  '${_greeting(DateTime.now())},',
                  style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
                ),
                const SizedBox(height: Gap.x4),
                Text(
                  greetingName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.displayLarge,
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
                colors: <Color>[
                  tokens.primary,
                  tokens.success,
                  tokens.warning,
                  tokens.streak,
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    // Quiet placeholder rows while the habit list loads.
    if (habitProvider.isLoading && habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: Gap.x24),
        ...List<Widget>.generate(3, (index) {
          return Container(
            height: 76,
            margin: const EdgeInsets.only(bottom: Insets.listGap),
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              borderRadius: BorderRadius.circular(Radii.card),
            ),
          );
        }),
      ];
    }

    // The habit stream failed and there is nothing cached to show.
    if (habitProvider.errorMessage != null && habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: Gap.x24),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.cloud_off_rounded, size: 28, color: tokens.inkMuted),
              const SizedBox(height: Gap.x12),
              Text(habitProvider.errorMessage!, style: textTheme.bodyMedium),
              const SizedBox(height: Gap.x4),
              TextButton(
                onPressed: habitProvider.retry,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
                ),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ];
    }

    // Nothing yet: an editorial empty page rather than a centred icon tile.
    if (habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: Gap.x40),
        const Align(
          alignment: Alignment.centerLeft,
          child: HorizonIllustration(size: 120),
        ),
        const SizedBox(height: Gap.x24),
        Text('A quiet day.', style: textTheme.headlineMedium),
        const SizedBox(height: Gap.x8),
        Text(
          'Add a habit and it will show up here.',
          style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
        ),
        const SizedBox(height: Gap.x24),
        PrimaryButton(label: 'Add a habit', onPressed: _openHabitForm),
      ];
    }

    final List<Widget> children = <Widget>[const SizedBox(height: Gap.x20)];

    // Completion data still loading.
    if (completion.isLoading) {
      children.add(
        Container(
          height: 120,
          decoration: BoxDecoration(
            color: tokens.surfaceMuted,
            borderRadius: BorderRadius.circular(Radii.card),
          ),
        ),
      );
    } else {
      children.add(_progressCard(context, scheduled, done));
    }

    if (completion.errorMessage != null) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: Gap.x8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  completion.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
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

    children.add(const SizedBox(height: Insets.section));
    children.add(const SectionHeader('Today'));
    if (scheduled.isEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.x4),
          child: Text(
            'Nothing scheduled today.',
            style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
          ),
        ),
      );
    }

    // One running index across both sections so the entrance stays staggered.
    int cardIndex = 0;

    for (final Habit habit in scheduled) {
      children.add(
        _habitRow(context, completion, habit, dimmed: false, index: cardIndex),
      );
      cardIndex++;
    }

    if (others.isNotEmpty) {
      children.add(const SizedBox(height: Gap.x16));
      children.add(
        Opacity(
          opacity: 0.6,
          child: const SectionHeader('Not scheduled today'),
        ),
      );
      for (final Habit habit in others) {
        children.add(
          _habitRow(context, completion, habit, dimmed: true, index: cardIndex),
        );
        cardIndex++;
      }
    }

    return children;
  }

  Widget _progressCard(BuildContext context, List<Habit> scheduled, int done) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (scheduled.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(Gap.x20),
        child: Row(
          children: [
            Icon(
              Icons.self_improvement_rounded,
              size: 28,
              color: tokens.inkMuted,
            ),
            const SizedBox(width: Gap.x12),
            Expanded(
              child: Text(
                'Nothing scheduled today. Enjoy your rest day.',
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            ),
          ],
        ),
      );
    }

    final bool allDone = done == scheduled.length;
    final int percent = ((done / scheduled.length) * 100).round();

    return AppCard(
      padding: const EdgeInsets.all(Gap.x20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$done of ${scheduled.length}',
                  style: AppTheme.tabular(textTheme.displayLarge!),
                ),
                const SizedBox(height: Gap.x4),
                Text(
                  'habits done today',
                  style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
                ),
                if (allDone) ...[
                  const SizedBox(height: Gap.x4),
                  Text(
                    'All done for today.',
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Gap.x16),
          ProgressRing(
            progress: done / scheduled.length,
            centerText: '$percent%',
          ),
        ],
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
    final AppTokens tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.listGap),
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
              color: tokens.error,
              borderRadius: BorderRadius.circular(Radii.card),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: Gap.x20),
            child: Icon(Icons.delete_rounded, color: tokens.background),
          ),
          child: HabitCard(
            habit: habit,
            dimmed: dimmed,
            isCompleted: completion.isCompleted(habit.id, _today),
            currentStreak: completion.streakFor(habit, _today).current,
            onToggle: dimmed ? null : () => _toggle(context, completion, habit),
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
