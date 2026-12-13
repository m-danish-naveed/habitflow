import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/habit.dart';
import 'package:habitflow/widgets/streak_tile.dart';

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

  testWidgets('shows streak numbers and handles taps', (tester) async {
    int taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: StreakTile(
            habit: makeHabit(),
            current: 4,
            best: 9,
            onTap: () => taps += 1,
          ),
        ),
      ),
    );

    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Study'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Best 9'), findsOneWidget);
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);

    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();

    expect(taps, 1);
  });
}
