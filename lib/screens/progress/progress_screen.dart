import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/completion_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_tokens.dart';
import '../../utils/date_keys.dart';
import '../../utils/progress_overview.dart';
import '../../utils/streak_calculator.dart';
import '../../utils/weekly_stats.dart';
import '../../widgets/app_card.dart';
import '../../widgets/illustrations.dart';
import '../../widgets/section_header.dart';
import '../../widgets/streak_tile.dart';
import '../../widgets/weekly_bar_chart.dart';
import '../habits/habit_form_screen.dart';
import 'streaks_screen.dart';

enum _ProgressPeriod { week, month }

/// Progress tab: weekly habit-by-day grid, monthly totals and streaks.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with WidgetsBindingObserver {
  DateTime _today = DateKeys.dateOnly(DateTime.now());
  _ProgressPeriod _period = _ProgressPeriod.week;

  /// 0 = this week, negative = earlier weeks. Never positive.
  int _weekOffset = 0;

  /// 0 = this month, negative = earlier months. Never positive.
  int _monthOffset = 0;

  static const List<String> _weekdayInitials = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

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
    // Coming back after midnight: move to the new day and period.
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final DateTime weekStart = DateKeys.addDays(
      DateKeys.startOfWeek(_today),
      _weekOffset * 7,
    );
    final DateTime monthStart = DateTime(
      _today.year,
      _today.month + _monthOffset,
      1,
    );

    // Reuse the already-loaded listeners: no new Firestore reads.
    final Map<String, Set<String>> completedByHabit = <String, Set<String>>{
      for (final Habit habit in habitProvider.habits)
        habit.id: completion.keysFor(habit.id),
    };

    final WeekSummary weekSummary = WeeklyStats.compute(
      habits: habitProvider.habits,
      completedByHabit: completedByHabit,
      weekStart: weekStart,
      today: _today,
    );

    final DateTime cutoff =
        DateKeys.parse(CompletionProvider.cutoffKeyFor(_today)) ??
        DateKeys.addDays(_today, -(CompletionProvider.windowDays - 1));
    final MonthOverview monthOverview = ProgressOverview.month(
      habits: habitProvider.habits,
      completedByHabit: completedByHabit,
      month: monthStart,
      today: _today,
      cutoff: cutoff,
    );

    // Week navigation stays inside the last 90 days.
    final DateTime previousWeekStart = DateKeys.addDays(weekStart, -7);
    final bool canGoBackWeek = !previousWeekStart.isBefore(cutoff);

    // Month navigation stays inside the earliest loaded month.
    final DateTime previousMonthStart = DateTime(
      monthStart.year,
      monthStart.month - 1,
      1,
    );
    final DateTime earliestMonth = DateTime(cutoff.year, cutoff.month, 1);
    final bool canGoBackMonth = !previousMonthStart.isBefore(earliestMonth);

    final bool isWeek = _period == _ProgressPeriod.week;
    final String rangeTitle;
    final String rangeSubtitle;
    final bool canGoBack;
    final bool canGoForward;
    final VoidCallback onBack;
    final VoidCallback onForward;
    final String backTooltip;
    final String forwardTooltip;

    if (isWeek) {
      final DateTime weekEnd = DateKeys.addDays(weekStart, 6);
      final DateFormat dayMonth = DateFormat('d MMM');
      final String weekRange =
          '${dayMonth.format(weekStart)} - ${dayMonth.format(weekEnd)}';
      rangeTitle = _weekOffset == 0
          ? 'This week'
          : _weekOffset == -1
          ? 'Last week'
          : weekRange;
      rangeSubtitle = _weekOffset >= -1 ? weekRange : '';
      canGoBack = canGoBackWeek;
      canGoForward = _weekOffset < 0;
      onBack = () => setState(() => _weekOffset -= 1);
      onForward = () => setState(() => _weekOffset += 1);
      backTooltip = 'Previous week';
      forwardTooltip = 'Next week';
    } else {
      final String monthName = DateFormat('MMMM yyyy').format(monthStart);
      rangeTitle = _monthOffset == 0
          ? 'This month'
          : _monthOffset == -1
          ? 'Last month'
          : monthName;
      rangeSubtitle = _monthOffset >= -1 ? monthName : '';
      canGoBack = canGoBackMonth;
      canGoForward = _monthOffset < 0;
      onBack = () => setState(() => _monthOffset -= 1);
      onForward = () => setState(() => _monthOffset += 1);
      backTooltip = 'Previous month';
      forwardTooltip = 'Next month';
    }

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x20,
            Insets.screenH,
            Gap.x40,
          ),
          children: [
            Text('Progress', style: textTheme.headlineMedium),
            const SizedBox(height: Gap.x12),
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<_ProgressPeriod>(
                segments: const <ButtonSegment<_ProgressPeriod>>[
                  ButtonSegment<_ProgressPeriod>(
                    value: _ProgressPeriod.week,
                    label: Text('Week'),
                  ),
                  ButtonSegment<_ProgressPeriod>(
                    value: _ProgressPeriod.month,
                    label: Text('Month'),
                  ),
                ],
                selected: <_ProgressPeriod>{_period},
                showSelectedIcon: false,
                onSelectionChanged: (Set<_ProgressPeriod> selection) {
                  setState(() => _period = selection.first);
                },
                style: ButtonStyle(
                  minimumSize: WidgetStateProperty.all(const Size(0, 48)),
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: Gap.x16),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(height: Gap.x12),
            _periodNavigator(
              context,
              title: rangeTitle,
              subtitle: rangeSubtitle,
              canGoBack: canGoBack,
              canGoForward: canGoForward,
              onBack: onBack,
              onForward: onForward,
              backTooltip: backTooltip,
              forwardTooltip: forwardTooltip,
            ),
            const SizedBox(height: Gap.x20),
            ..._buildBody(
              context,
              habitProvider,
              completion,
              weekSummary,
              monthOverview,
            ),
          ],
        ),
      ),
    );
  }

  Widget _periodNavigator(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool canGoBack,
    required bool canGoForward,
    required VoidCallback onBack,
    required VoidCallback onForward,
    required String backTooltip,
    required String forwardTooltip,
  }) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final ButtonStyle arrowStyle = IconButton.styleFrom(
      backgroundColor: tokens.surface,
      disabledBackgroundColor: tokens.surfaceMuted,
      foregroundColor: tokens.ink,
      disabledForegroundColor: tokens.inkFaint,
      side: BorderSide(color: tokens.border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.button),
      ),
      minimumSize: const Size(44, 44),
    );

    return Row(
      children: [
        IconButton(
          tooltip: backTooltip,
          onPressed: canGoBack ? onBack : null,
          style: arrowStyle,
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
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          tooltip: forwardTooltip,
          onPressed: canGoForward ? onForward : null,
          style: arrowStyle,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }

  List<Widget> _buildBody(
    BuildContext context,
    HabitProvider habitProvider,
    CompletionProvider completion,
    WeekSummary weekSummary,
    MonthOverview monthOverview,
  ) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (habitProvider.isLoading && habitProvider.habits.isEmpty) {
      return _placeholders(context);
    }

    if (habitProvider.habits.isEmpty) {
      return <Widget>[
        const SizedBox(height: Gap.x24),
        const Align(
          alignment: Alignment.centerLeft,
          child: OnboardingIllustration(variant: 0, size: 120),
        ),
        const SizedBox(height: Gap.x24),
        Text('No progress yet.', style: textTheme.headlineMedium),
        const SizedBox(height: Gap.x8),
        Text(
          'Add a habit on the Today tab to start tracking.',
          style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
        ),
      ];
    }

    final List<Widget> children = <Widget>[];

    if (completion.isLoading) {
      return _placeholders(context);
    }

    final bool isWeek = _period == _ProgressPeriod.week;
    if (isWeek) {
      children.add(
        _summaryCard(
          context,
          total: PeriodTotal(
            done: weekSummary.totalDone,
            scheduled: weekSummary.totalScheduled,
          ),
          sentence: _summarySentence(
            done: weekSummary.totalDone,
            scheduled: weekSummary.totalScheduled,
            isCurrent: _weekOffset == 0,
            noun: 'week',
          ),
          showIncludesToday: _weekOffset == 0 && weekSummary.rate != null,
        ),
      );
    } else {
      children.add(
        _summaryCard(
          context,
          total: monthOverview.total,
          sentence: _summarySentence(
            done: monthOverview.total.done,
            scheduled: monthOverview.total.scheduled,
            isCurrent: _monthOffset == 0,
            noun: 'month',
          ),
          showIncludesToday:
              _monthOffset == 0 && monthOverview.total.rate != null,
        ),
      );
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

    if (isWeek) {
      children.add(const SizedBox(height: Insets.section));
      children.add(const SectionHeader('Habit by day'));
      children.add(
        _weekMatrixCard(context, habitProvider.habits, completion, weekSummary),
      );
      children.add(const SizedBox(height: Gap.x12));
      children.add(_weekLegend(context));

      children.add(const SizedBox(height: Insets.section));
      children.add(
        AppCard(
          padding: const EdgeInsets.all(Gap.x16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Daily completion', style: textTheme.titleMedium),
              const SizedBox(height: Gap.x12),
              WeeklyBarChart(days: weekSummary.days, today: _today),
            ],
          ),
        ),
      );
    } else {
      children.add(const SizedBox(height: Insets.section));
      children.add(const SectionHeader('Week by week'));
      children.add(_monthWeeksCard(context, monthOverview));

      children.add(const SizedBox(height: Insets.section));
      children.add(const SectionHeader('By habit'));
      children.add(_monthHabitsCard(context, monthOverview));
    }

    children.add(const SizedBox(height: Insets.section));
    children.add(_streaksSection(context, habitProvider, completion));

    children.add(const SizedBox(height: Gap.x12));
    children.add(
      Text(
        'Progress is based on the last 90 days of history.',
        style: textTheme.labelSmall?.copyWith(
          color: tokens.inkMuted,
          fontWeight: FontWeight.w400,
        ),
      ),
    );

    return children;
  }

  String _summarySentence({
    required int done,
    required int scheduled,
    required bool isCurrent,
    required String noun,
  }) {
    if (scheduled == 0) {
      if (isCurrent) {
        return 'Nothing scheduled this $noun.';
      }
      return 'Nothing was scheduled that $noun.';
    }
    final String which = isCurrent ? 'this' : 'that';
    return 'You completed $done of $scheduled habits $which $noun.';
  }

  Widget _summaryCard(
    BuildContext context, {
    required PeriodTotal total,
    required String sentence,
    required bool showIncludesToday,
  }) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double? rate = total.rate;
    final String percent = rate == null ? '-' : '${(rate * 100).round()}%';

    return AppCard(
      padding: const EdgeInsets.all(Gap.x20),
      child: Row(
        children: [
          Text(
            percent,
            style: AppTheme.tabular(
              textTheme.displayLarge!.copyWith(
                color: rate == 1.0 ? tokens.success : tokens.primary,
              ),
            ),
          ),
          const SizedBox(width: Gap.x16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sentence,
                  style: textTheme.bodyLarge?.copyWith(color: tokens.ink),
                ),
                if (showIncludesToday) ...[
                  const SizedBox(height: Gap.x8),
                  Text(
                    'Includes today so far.',
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.inkMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _weekMatrixCard(
    BuildContext context,
    List<Habit> habits,
    CompletionProvider completion,
    WeekSummary summary,
  ) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime today = DateKeys.dateOnly(_today);

    final List<Habit> rows = habits
        .where(
          (Habit habit) =>
              habit.isActive &&
              summary.days.any(
                (DayStat day) => ProgressOverview.scheduledOn(habit, day.date),
              ),
        )
        .toList();

    return AppCard(
      padding: const EdgeInsets.fromLTRB(Gap.x12, Gap.x16, Gap.x12, Gap.x12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  'Habit',
                  style: textTheme.labelSmall?.copyWith(color: tokens.inkMuted),
                ),
              ),
              for (final DayStat day in summary.days)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        _weekdayInitials[day.date.weekday - 1],
                        style: textTheme.labelSmall?.copyWith(
                          color: day.date == today
                              ? tokens.primary
                              : tokens.inkMuted,
                          fontWeight: day.date == today
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${day.date.day}',
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: day.date == today
                              ? tokens.primary
                              : tokens.inkMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.x12),
          const Divider(height: 1),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.x20),
              child: Text(
                'No habits scheduled this week.',
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            )
          else
            for (int i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: AppColors.categoryColor(rows[i].category),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              rows[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final DayStat day in summary.days)
                      Expanded(
                        child: Center(
                          child: _DayStatusCell(
                            habit: rows[i],
                            day: day.date,
                            isFuture: day.isFuture,
                            completed: completion.isCompleted(
                              rows[i].id,
                              day.date,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _weekLegend(BuildContext context) {
    final AppTokens tokens = context.tokens;

    return Wrap(
      spacing: Gap.x16,
      runSpacing: Gap.x8,
      children: [
        _LegendItem(
          marker: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: tokens.success,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 10,
              color: LightPalette.surface,
            ),
          ),
          label: 'Done',
        ),
        _LegendItem(
          marker: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tokens.inkMuted, width: 1.5),
            ),
          ),
          label: 'Missed',
        ),
        _LegendItem(
          marker: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: tokens.inkFaint,
              shape: BoxShape.circle,
            ),
          ),
          label: 'Upcoming',
        ),
        _LegendItem(
          marker: Container(width: 10, height: 2, color: tokens.inkFaint),
          label: 'Not scheduled',
        ),
      ],
    );
  }

  Widget _monthWeeksCard(BuildContext context, MonthOverview overview) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<WeekPart> weeks = overview.weeks
        .where((WeekPart week) => week.total.scheduled > 0)
        .toList();

    return AppCard(
      padding: EdgeInsets.zero,
      child: weeks.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Gap.x16),
              child: Text(
                'No habits scheduled this month.',
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < weeks.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(Gap.x16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _weekRangeLabel(weeks[i]),
                                style: textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: Gap.x8),
                            Text(
                              '${weeks[i].total.done} of '
                              '${weeks[i].total.scheduled}',
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.inkMuted,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Gap.x12),
                        _ProgressBar(rate: weeks[i].total.rate),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  String _weekRangeLabel(WeekPart week) {
    if (week.startDate == week.endDate) {
      return DateFormat('d MMM').format(week.startDate);
    }
    if (week.startDate.month == week.endDate.month &&
        week.startDate.year == week.endDate.year) {
      return '${week.startDate.day}–${week.endDate.day} '
          '${DateFormat('MMM').format(week.endDate)}';
    }
    final DateFormat dayMonth = DateFormat('d MMM');
    return '${dayMonth.format(week.startDate)} – '
        '${dayMonth.format(week.endDate)}';
  }

  Widget _monthHabitsCard(BuildContext context, MonthOverview overview) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<HabitPart> parts = List<HabitPart>.from(overview.habits)
      ..sort((HabitPart a, HabitPart b) {
        final double ar = a.total.rate ?? 0;
        final double br = b.total.rate ?? 0;
        if (br != ar) {
          return br.compareTo(ar);
        }
        return a.habit.title.toLowerCase().compareTo(
          b.habit.title.toLowerCase(),
        );
      });

    return AppCard(
      padding: EdgeInsets.zero,
      child: parts.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Gap.x16),
              child: Text(
                'No scheduled habits this month.',
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < parts.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(Gap.x16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: AppColors.categoryColor(
                                  parts[i].habit.category,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                parts[i].habit.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: Gap.x8),
                            Text(
                              '${parts[i].total.done} of '
                              '${parts[i].total.scheduled} days',
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.inkMuted,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Gap.x12),
                        _ProgressBar(rate: parts[i].total.rate),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _streaksSection(
    BuildContext context,
    HabitProvider habitProvider,
    CompletionProvider completion,
  ) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final entries = habitProvider.habits
        .map(
          (habit) =>
              (habit: habit, streak: completion.streakFor(habit, _today)),
        )
        .toList();
    final List<({Habit habit, StreakResult streak})> active =
        entries.where((entry) => entry.streak.current > 0).toList()
          ..sort((a, b) {
            final int byStreak = b.streak.current.compareTo(a.streak.current);
            if (byStreak != 0) {
              return byStreak;
            }
            return a.habit.title.toLowerCase().compareTo(
              b.habit.title.toLowerCase(),
            );
          });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Streaks',
          trailing: TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StreaksScreen()),
              );
            },
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('View all'),
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: active.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Gap.x16),
                  child: Text(
                    'No active streaks yet. Tick a habit today to start one.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < active.length && i < 3; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      StreakTile(
                        habit: active[i].habit,
                        current: active[i].streak.current,
                        best: active[i].streak.best,
                        onTap: () => _openHabit(context, active[i].habit),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  void _openHabit(BuildContext context, Habit habit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HabitFormScreen(habit: habit)),
    );
  }

  List<Widget> _placeholders(BuildContext context) {
    final AppTokens tokens = context.tokens;

    return <Widget>[
      Container(
        height: 104,
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      ),
      const SizedBox(height: Gap.x16),
      Container(
        height: 240,
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      ),
      const SizedBox(height: Gap.x16),
      Container(
        height: 200,
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      ),
    ];
  }
}

class _DayStatusCell extends StatelessWidget {
  const _DayStatusCell({
    required this.habit,
    required this.day,
    required this.isFuture,
    required this.completed,
  });

  final Habit habit;
  final DateTime day;
  final bool isFuture;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final bool scheduled = ProgressOverview.scheduledOn(habit, day);

    final String status;
    if (!scheduled) {
      status = 'not scheduled';
    } else if (isFuture) {
      status = 'upcoming';
    } else if (completed) {
      status = 'done';
    } else {
      status = 'missed';
    }

    final Widget marker;
    if (!scheduled) {
      marker = const SizedBox(width: 22, height: 22);
    } else if (isFuture) {
      marker = Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: tokens.inkFaint,
            shape: BoxShape.circle,
          ),
        ),
      );
    } else if (completed) {
      marker = Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: tokens.success,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check_rounded, size: 14, color: LightPalette.surface),
      );
    } else {
      marker = Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: tokens.inkMuted, width: 1.5),
        ),
      );
    }

    return Semantics(
      label: '${habit.title}, ${DateFormat('EEE d MMM').format(day)}: $status',
      child: ExcludeSemantics(
        child: SizedBox(width: 22, height: 22, child: Center(child: marker)),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.marker, required this.label});

  final Widget marker;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 14, height: 14, child: Center(child: marker)),
        const SizedBox(width: 6),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.inkMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.rate});

  final double? rate;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final double cleaned = (rate ?? 0).clamp(0.0, 1.0).toDouble();
    final bool complete = cleaned >= 1.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: cleaned,
        minHeight: 6,
        backgroundColor: tokens.surfaceMuted,
        color: complete ? tokens.success : tokens.primary,
      ),
    );
  }
}
