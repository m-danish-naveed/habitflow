import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/app_lock_provider.dart';
import 'package:habitflow/services/app_lock_service.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:habitflow/utils/lock_timeout.dart';
import 'package:habitflow/widgets/app_lock_gate.dart';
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
  Widget wrap({
    required AppLockProvider provider,
    required bool signedIn,
  }) {
    return ChangeNotifierProvider<AppLockProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: const Scaffold(body: Text('content')),
        builder: (context, child) => AppLockGate(
          signedIn: signedIn,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  AppLockProvider buildProvider(FakeAppLockService fake, {bool enabled = true}) {
    return AppLockProvider(
      fake,
      SettingsService(),
      enabled: enabled,
      timeout: LockTimeout.oneMinute,
      startLocked: enabled,
    );
  }

  testWidgets('shows the lock screen when locked and signed in', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeAppLockService fake = FakeAppLockService()
      // The automatic cold-start prompt is cancelled.
      ..outcomes.add(AuthOutcome.cancelled);
    final AppLockProvider provider = buildProvider(fake);
    addTearDown(provider.dispose);

    await tester.pumpWidget(wrap(provider: provider, signedIn: true));
    await tester.pumpAndSettle();

    expect(find.text('HabitFlow is locked'), findsOneWidget);
  });

  testWidgets('shows the child when signed out', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeAppLockService fake = FakeAppLockService();
    final AppLockProvider provider = buildProvider(fake);
    addTearDown(provider.dispose);

    await tester.pumpWidget(wrap(provider: provider, signedIn: false));
    await tester.pumpAndSettle();

    expect(find.text('content'), findsOneWidget);
    expect(find.text('HabitFlow is locked'), findsNothing);
  });

  testWidgets('shows the child when the lock is disabled', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeAppLockService fake = FakeAppLockService();
    final AppLockProvider provider = buildProvider(fake, enabled: false);
    addTearDown(provider.dispose);

    await tester.pumpWidget(wrap(provider: provider, signedIn: true));
    await tester.pumpAndSettle();

    expect(find.text('content'), findsOneWidget);
    expect(find.text('HabitFlow is locked'), findsNothing);
  });

  testWidgets('a successful unlock reveals the child', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeAppLockService fake = FakeAppLockService()
      ..outcomes.add(AuthOutcome.cancelled) // cold start
      ..outcomes.add(AuthOutcome.success); // manual tap
    final AppLockProvider provider = buildProvider(fake);
    addTearDown(provider.dispose);

    await tester.pumpWidget(wrap(provider: provider, signedIn: true));
    await tester.pumpAndSettle();
    expect(find.text('HabitFlow is locked'), findsOneWidget);

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(find.text('content'), findsOneWidget);
    expect(find.text('HabitFlow is locked'), findsNothing);
  });
}
