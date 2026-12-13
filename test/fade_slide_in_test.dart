import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/widgets/fade_slide_in.dart';

void main() {
  FadeTransition fadeOf(WidgetTester tester) {
    return tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(FadeSlideIn),
        matching: find.byType(FadeTransition),
      ),
    );
  }

  testWidgets('starts transparent and ends fully visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FadeSlideIn(child: Text('Habit')),
        ),
      ),
    );

    expect(fadeOf(tester).opacity.value, 0.0);

    await tester.pumpAndSettle();

    expect(fadeOf(tester).opacity.value, 1.0);
  });

  testWidgets('reduced motion shows the final state immediately',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: true),
                child: const FadeSlideIn(child: Text('Habit')),
              );
            },
          ),
        ),
      ),
    );

    expect(fadeOf(tester).opacity.value, 1.0);
  });
}
