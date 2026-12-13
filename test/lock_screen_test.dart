import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/app_lock_provider.dart';
import 'package:habitflow/services/app_lock_service.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:habitflow/utils/lock_timeout.dart';
import 'package:habitflow/widgets/lock_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAppLockService implements AppLockService {
  final List<AuthOutcome> outcomes = <AuthOutcome>[];

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    return outcomes.isEmpty ? AuthOutcome.failed : outcomes.removeAt(0);
  }
}

void main() {
  testWidgets('shows the lock text and calls onUnlock', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppLockProvider provider = AppLockProvider(
      FakeAppLockService(),
      SettingsService(),
      enabled: true,
      timeout: LockTimeout.oneMinute,
      startLocked: true,
    );
    addTearDown(provider.dispose);

    int unlocks = 0;

    await tester.pumpWidget(
      ChangeNotifierProvider<AppLockProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Scaffold(
            body: LockScreen(onUnlock: () async => unlocks += 1),
          ),
        ),
      ),
    );

    expect(find.text('HabitFlow is locked'), findsOneWidget);

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(unlocks, 1);
  });

  testWidgets('shows the provider message', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeAppLockService fake = FakeAppLockService()
      ..outcomes.add(AuthOutcome.failed);
    final AppLockProvider provider = AppLockProvider(
      fake,
      SettingsService(),
      enabled: true,
      timeout: LockTimeout.oneMinute,
      startLocked: true,
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppLockProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Scaffold(body: LockScreen(onUnlock: () async {})),
        ),
      ),
    );

    await provider.unlock();
    await tester.pump();

    expect(
      find.text('Could not verify you. Please try again.'),
      findsOneWidget,
    );
  });
}
