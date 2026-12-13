import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/theme/app_tokens.dart';
import 'package:habitflow/widgets/app_card.dart';
import 'package:habitflow/widgets/brand_mark.dart';
import 'package:habitflow/widgets/user_avatar.dart';

// Plain ThemeData plus tokens: AppTheme would try to download google_fonts.
final ThemeData _testTheme = ThemeData(
  useMaterial3: true,
  extensions: const <ThemeExtension<dynamic>>[AppTokens.light],
);

void main() {
  testWidgets('Wordmark renders and reads as HabitFlow', (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        theme: _testTheme,
        home: const Scaffold(body: Wordmark()),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('HabitFlow'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('UserAvatar and AppCard render', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: _testTheme,
        home: const Scaffold(
          body: Column(
            children: <Widget>[
              UserAvatar(name: 'Ali', size: 48),
              AppCard(child: Text('Body')),
            ],
          ),
        ),
      ),
    );

    expect(find.text('A'), findsOneWidget);
    expect(find.text('Body'), findsOneWidget);
  });
}
