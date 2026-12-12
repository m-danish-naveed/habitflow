import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/widgets/day_picker.dart';

void main() {
  Widget wrap(DayPicker picker) {
    return MaterialApp(
      home: Scaffold(body: picker),
    );
  }

  testWidgets('tapping Wednesday adds day 3 in sorted order', (tester) async {
    List<int> result = <int>[];

    await tester.pumpWidget(
      wrap(
        DayPicker(
          selectedDays: const <int>[1],
          onChanged: (days) => result = days,
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('day-3')));
    await tester.pumpAndSettle();

    expect(result, <int>[1, 3]);
  });

  testWidgets('Every day selects all seven days', (tester) async {
    List<int> result = <int>[];

    await tester.pumpWidget(
      wrap(
        DayPicker(
          selectedDays: const <int>[1],
          onChanged: (days) => result = days,
        ),
      ),
    );

    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();

    expect(result, <int>[1, 2, 3, 4, 5, 6, 7]);
  });

  testWidgets('Weekdays selects Monday to Friday', (tester) async {
    List<int> result = <int>[];

    await tester.pumpWidget(
      wrap(
        DayPicker(
          selectedDays: const <int>[1],
          onChanged: (days) => result = days,
        ),
      ),
    );

    await tester.tap(find.text('Weekdays'));
    await tester.pumpAndSettle();

    expect(result, <int>[1, 2, 3, 4, 5]);
  });
}
