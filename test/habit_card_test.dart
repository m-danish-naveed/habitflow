import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/widgets/habit_card.dart';

void main() {
  Habit makeHabit() => Habit(
    id: 'h1',
    title: 'Read',
    category: 'Study',
    description: '',
    scheduledDays: const <int>[1],
    reminderTime: null,
    isActive: true,
    createdAt: DateTime(2026, 1, 1),
  );

  // Plain Material theme: AppTheme would trigger a google_fonts download,
  // which fails in tests.
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: child),
    );
  }

  group('HabitCard tick button', () {
    testWidgets('tapping the tick calls onToggle once', (tester) async {
      int taps = 0;

      await tester.pumpWidget(
        wrap(HabitCard(habit: makeHabit(), onToggle: () => taps++)),
      );

      expect(find.byIcon(Icons.check_rounded), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('tick-button')));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('a completed habit shows the check icon', (tester) async {
      await tester.pumpWidget(
        wrap(
          HabitCard(
            habit: makeHabit(),
            isCompleted: true,
            onToggle: () {},
          ),
        ),
      );

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('there is no tick button without onToggle', (tester) async {
      await tester.pumpWidget(wrap(HabitCard(habit: makeHabit())));

      expect(find.byKey(const ValueKey<String>('tick-button')), findsNothing);
    });
  });

  group('HabitCard streak badge', () {
    testWidgets('shows the flame and the count', (tester) async {
      await tester.pumpWidget(
        wrap(HabitCard(habit: makeHabit(), currentStreak: 3)),
      );

      expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('the number updates with an animation', (tester) async {
      await tester.pumpWidget(
        wrap(HabitCard(habit: makeHabit(), currentStreak: 3)),
      );
      expect(find.text('3'), findsOneWidget);

      await tester.pumpWidget(
        wrap(HabitCard(habit: makeHabit(), currentStreak: 4)),
      );
      await tester.pumpAndSettle();

      expect(find.text('4'), findsOneWidget);
      expect(find.text('3'), findsNothing);
    });
  });
}
