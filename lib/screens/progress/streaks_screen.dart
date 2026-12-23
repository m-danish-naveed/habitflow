import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/completion_provider.dart';
import '../../providers/habit_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../utils/date_keys.dart';
import '../../widgets/app_card.dart';
import '../../widgets/streak_tile.dart';
import '../habits/habit_form_screen.dart';

/// Full streak list with category filters.
class StreaksScreen extends StatefulWidget {
  const StreaksScreen({super.key});

  @override
  State<StreaksScreen> createState() => _StreaksScreenState();
}

class _StreaksScreenState extends State<StreaksScreen> {
  String _category = 'All';
  bool _showInactive = false;

  @override
  Widget build(BuildContext context) {
    final HabitProvider habitProvider = context.watch<HabitProvider>();
    final CompletionProvider completion = context.watch<CompletionProvider>();
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime today = DateKeys.dateOnly(DateTime.now());

    final entries =
        habitProvider.habits
            .where((habit) => _category == 'All' || habit.category == _category)
            .map(
              (habit) =>
                  (habit: habit, streak: completion.streakFor(habit, today)),
            )
            .where((entry) => _showInactive || entry.streak.current > 0)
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

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(title: const Text('Streaks')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x16,
            Insets.screenH,
            Gap.x40,
          ),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final String category in <String>[
                  'All',
                  ...HabitCategories.all,
                ])
                  ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: Gap.x16),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Show habits with no streak',
                  style: textTheme.bodyMedium,
                ),
                value: _showInactive,
                onChanged: (value) => setState(() => _showInactive = value),
              ),
            ),
            const SizedBox(height: Gap.x16),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Gap.x32),
                child: Text(
                  'No streaks to show yet. Tick a habit today to start one.',
                  style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
                ),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < entries.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      StreakTile(
                        habit: entries[i].habit,
                        current: entries[i].streak.current,
                        best: entries[i].streak.best,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  HabitFormScreen(habit: entries[i].habit),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: Gap.x16),
            Text(
              'Streaks are calculated from the last 90 days.',
              style: textTheme.labelSmall?.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
