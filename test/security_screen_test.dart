import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/app_lock_provider.dart';
import 'package:habitflow/screens/profile/security_screen.dart';
import 'package:habitflow/services/app_lock_service.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:habitflow/utils/lock_timeout.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAppLockService implements AppLockService {
  @override
  Future<bool> isSupported() async => true;

  @override
  Future<AuthOutcome> authenticate(String reason) async => AuthOutcome.failed;
}

void main() {
  testWidgets('shows the app lock card on the security page', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppLockProvider provider = AppLockProvider(
      FakeAppLockService(),
      SettingsService(),
      enabled: true,
      timeout: LockTimeout.fiveMinutes,
      startLocked: false,
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppLockProvider>.value(
        value: provider,
        child: MaterialApp(
          // Plain theme: AppTheme would try to download google_fonts.
          theme: ThemeData(useMaterial3: true),
          home: const SecurityScreen(),
        ),
      ),
    );

    expect(find.text('Security'), findsOneWidget);
    expect(find.text('App lock'), findsOneWidget);
    expect(find.text('Lock after'), findsOneWidget);
  });
}
