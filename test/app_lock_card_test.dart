import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/app_lock_provider.dart';
import 'package:habitflow/services/app_lock_service.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:habitflow/utils/lock_timeout.dart';
import 'package:habitflow/widgets/app_lock_card.dart';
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
  Widget wrap(AppLockProvider provider) {
    return ChangeNotifierProvider<AppLockProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: const Scaffold(body: AppLockCard()),
      ),
    );
  }

  AppLockProvider buildProvider({
    bool enabled = false,
    LockTimeout timeout = LockTimeout.oneMinute,
  }) {
    return AppLockProvider(
      FakeAppLockService(),
      SettingsService(),
      enabled: enabled,
      timeout: timeout,
      startLocked: false,
    );
  }

  testWidgets('the switch reflects the provider', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppLockProvider provider = buildProvider(enabled: true);
    addTearDown(provider.dispose);

    await tester.pumpWidget(wrap(provider));

    final Switch switchWidget = tester.widget<Switch>(find.byType(Switch));
    expect(switchWidget.value, isTrue);
  });

  testWidgets('the lock-after segments only show when enabled',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppLockProvider disabled = buildProvider();
    addTearDown(disabled.dispose);

    await tester.pumpWidget(wrap(disabled));
    expect(find.text('Lock after'), findsNothing);

    final AppLockProvider enabled = buildProvider(enabled: true);
    addTearDown(enabled.dispose);

    await tester.pumpWidget(wrap(enabled));
    await tester.pumpAndSettle();
    expect(find.text('Lock after'), findsOneWidget);
  });

  testWidgets('tapping five minutes changes the timeout', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppLockProvider provider = buildProvider(enabled: true);
    addTearDown(provider.dispose);

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('lock-fiveMinutes')));
    await tester.pumpAndSettle();

    expect(provider.timeout, LockTimeout.fiveMinutes);
  });
}
