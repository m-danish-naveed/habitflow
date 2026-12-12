import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/theme_provider.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:habitflow/widgets/appearance_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('tapping a segment changes the theme mode', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final ThemeProvider provider = ThemeProvider(
      SettingsService(),
      ThemeMode.system,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: provider,
        child: MaterialApp(
          // Plain theme: AppTheme would try to download google_fonts.
          theme: ThemeData(useMaterial3: true),
          home: const Scaffold(body: AppearanceCard()),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('theme-dark')));
    await tester.pumpAndSettle();
    expect(provider.mode, ThemeMode.dark);

    await tester.tap(find.byKey(const ValueKey<String>('theme-light')));
    await tester.pumpAndSettle();
    expect(provider.mode, ThemeMode.light);
  });
}
