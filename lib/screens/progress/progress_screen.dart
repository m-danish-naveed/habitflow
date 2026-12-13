import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/completion_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_keys.dart';
import '../../utils/streak_calculator.dart';
import '../../utils/weekly_stats.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/streak_tile.dart';
import '../../widgets/weekly_bar_chart.dart';
import '../habits/habit_form_screen.dart';
import 'streaks_screen.dart';

/// Progress tab: weekly summary, bar chart and streak list.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with WidgetsBindingObserver {
  DateTime _today = DateKeys.dateOnly(DateTime.now());

  /// 0 = this week, negative = earlier weeks. Never positive.
  int _weekOffset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back after midnight: move to the new day and week.
    if (state == AppLifecycleState.resumed) {
      final DateTime today = DateKeys.dateOnly(DateTime.now());
      if (today != _today) {
        setState(() => _today = today);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final HabitProvider habitProvider = context.watch<HabitProvider>();
    final CompletionProvider completion = context.watch<CompletionProvider>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    final DateTime weekStart = DateKeys.addDays(
      DateKeys.startOfWeek(_today),
      _weekOffset * 7,
    );

    // Reuse the Phase 3 listeners: no new Firestore reads for the chart.
    final Map<String, Set<String>> completedByHabit = <String, Set<String>>{
      for (final Habit habit in habitProvider.habits)
        habit.id: completion.keysFor(habit.id),
    };

    final WeekSummary summary = WeeklyStats.compute(
      habits: habitProvider.habits,
      completedByHabit: completedByHabit,
      weekStart: weekStart,
      today: _today,
    );

    // Only the last 90 days are loaded, so there is no data further back.
    final DateTime? cutoff = DateKeys.parse(
      CompletionProvider.cutoffKeyFor(_today),
    );
    final DateTime previousWeekStart = DateKeys.addDays(weekStart, -7);
    final bool canGoBack =
        cutoff != null && !previousWeekStart.isBefore(cutoff);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Progress',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _weekNavigator(
              context,
              weekStart: weekStart,
              canGoBack: canGoBack,
              subtitleColor: subtitleColor,
            ),
            const SizedBox(height: 16),
            ..._buildBody(
              context,
              habitProvider,
              completion,
              summary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekNavigator(
    BuildContext context, {
    required DateTime weekStart,
    required bool canGoBack,
    required Color subtitleColor,
  }) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime weekEnd = DateKeys.addDays(weekStart, 6);
    final DateFormat dayMonth = DateFormat('d MMM');
    final String rangeLabel =
        '${dayMonth.format(weekStart)} - ${dayMonth.format(weekEnd)}';

    final String title;
    if (_weekOffset == 0) {
      title = 'This week';
    } else if (_weekOffset == -1) {
      title = 'Last week';
    } else {
      title = rangeLabel;
    }

    return Row(
      children: [
        IconButton(
          onPressed: canGoBack
              ? () => setState(() => _weekOffset -= 1)
              : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                rangeLabel,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: subtitleColor),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _weekOffset == 0
              ? null
              : () => setState(() => _weekOffset += 1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }

  List<Widget> _buildBody(
    BuildContext context,
    HabitProvider habitProvider,
    CompletionProvider completion,
    WeekSummary summary,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    if (habitProvider.isLoading && habitProvider.habits.isEmpty) {
      return _placeholders(context);
    }

    if (habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: 48),
        Center(
          child: Icon(
            Icons.insights_rounded,
            size: 56,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'No progress yet',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          'Add a habit on the Today tab to start tracking.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
        ),
      ];
    }

    final List<Widget> children = <Widget>[];

    if (completion.isLoading) {
      children.addAll(_placeholders(context));
    } else {
      children.add(_summaryCard(context, summary));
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

    children.add(const SizedBox(height: 16));
    children.add(
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily completion',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              WeeklyBarChart(days: summary.days, today: _today),
            ],
          ),
        ),
      ),
    );

    children.add(const SizedBox(height: 24));

    // Compact streak overview: best value, how many are on track, top three.
    final entries = habitProvider.habits
        .map(
          (habit) => (
            habit: habit,
            streak: completion.streakFor(habit, _today),
          ),
        )
        .toList();
    final List<({Habit habit, StreakResult streak})> active = entries
        .where((entry) => entry.streak.current > 0)
        .toList()
      ..sort((a, b) {
        final int byStreak = b.streak.current.compareTo(a.streak.current);
        if (byStreak != 0) {
          return byStreak;
        }
        return a.habit.title.toLowerCase().compareTo(
          b.habit.title.toLowerCase(),
        );
      });

    int best = 0;
    for (final entry in entries) {
      if (entry.streak.current > best) {
        best = entry.streak.current;
      }
    }

    children.add(
      Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.categoryColor('Fitness'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Streaks',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _stat(context, '$best', 'Best streak')),
                  Expanded(
                    child: _stat(
                      context,
                      '${active.length}',
                      active.length == 1
                          ? 'Habit on track'
                          : 'Habits on track',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (active.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No active streaks yet. Tick a habit today to start one.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: subtitleColor,
                    ),
                  ),
                )
              else
                ...active.take(3).map(
                  (entry) => StreakTile(
                    habit: entry.habit,
                    current: entry.streak.current,
                    best: entry.streak.best,
                    onTap: () => _openHabit(context, entry.habit),
                  ),
                ),
              if (habitProvider.habits.isNotEmpty) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const StreaksScreen(),
                      ),
                    );
                  },
                  child: const Text('View all streaks'),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    children.add(const SizedBox(height: 8));
    children.add(
      Text(
        'Streaks are calculated from the last 90 days.',
        style: textTheme.bodySmall?.copyWith(color: subtitleColor),
      ),
    );

    return children;
  }

  Widget _stat(BuildContext context, String value, String label) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: [
        Text(
          value,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(color: subtitleColor),
        ),
      ],
    );
  }

  void _openHabit(BuildContext context, Habit habit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HabitFormScreen(habit: habit),
      ),
    );
  }

  List<Widget> _placeholders(BuildContext context) {
    final Color placeholderColor = Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest;

    return <Widget>[
      Container(
        height: 120,
        decoration: BoxDecoration(
          color: placeholderColor,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        height: 240,
        decoration: BoxDecoration(
          color: placeholderColor,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    ];
  }

  Widget _summaryCard(BuildContext context, WeekSummary summary) {
    final ThemeData theme = Theme.of(context);
    final Color subtitleColor = theme.colorScheme.onSurfaceVariant;
    final double? rate = summary.rate;

    final String percent = rate == null ? '-' : '${(rate * 100).round()}%';

    final String base;
    if (rate == null) {
      base = _weekOffset == 0
          ? 'Nothing scheduled this week.'
          : 'Nothing was scheduled this week.';
    } else if (rate >= 0.8) {
      base = 'Excellent week!';
    } else if (rate >= 0.5) {
      base = 'Good progress, keep going.';
    } else {
      base = 'Every day is a fresh start.';
    }
    final String message = _weekOffset == 0
        ? '$base Includes today so far.'
        : base;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            ProgressRing(progress: rate ?? 0, centerText: percent),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${summary.totalDone} of ${summary.totalScheduled} completed',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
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

}

