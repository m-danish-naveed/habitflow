import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/app_lock_provider.dart';
import 'package:habitflow/services/app_lock_service.dart';
import 'package:habitflow/services/settings_service.dart';
import 'package:habitflow/utils/lock_timeout.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAppLockService implements AppLockService {
  final List<AuthOutcome> outcomes = <AuthOutcome>[];
  final List<String> reasons = <String>[];

  bool supported = true;
  Completer<void>? gate;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    reasons.add(reason);
    final AuthOutcome outcome = outcomes.isEmpty
        ? AuthOutcome.failed
        : outcomes.removeAt(0);
    if (gate != null) {
      await gate!.future;
    }
    return outcome;
  }
}

final DateTime zeroClock = DateTime(2026, 12, 12, 10);

void main() {
  late FakeAppLockService fake;
  late SettingsService settings;
  DateTime now = zeroClock;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    fake = FakeAppLockService();
    settings = SettingsService();
    now = zeroClock;
  });

  AppLockProvider makeProvider({
    bool enabled = true,
    LockTimeout timeout = LockTimeout.oneMinute,
    bool startLocked = true,
  }) {
    return AppLockProvider(
      fake,
      settings,
      enabled: enabled,
      timeout: timeout,
      startLocked: startLocked,
      clock: () => now,
    );
  }

  group('AppLockProvider.unlock', () {
    test('success unlocks', () async {
      fake.outcomes.add(AuthOutcome.success);
      final AppLockProvider provider = makeProvider();

      await provider.unlock();

      expect(provider.locked, isFalse);
      expect(provider.message, isNull);
      provider.dispose();
    });

    test('cancelled stays locked with no message', () async {
      fake.outcomes.add(AuthOutcome.cancelled);
      final AppLockProvider provider = makeProvider();

      await provider.unlock();

      expect(provider.locked, isTrue);
      expect(provider.message, isNull);
      provider.dispose();
    });

    test('lockout shows the lockout message', () async {
      fake.outcomes.add(AuthOutcome.lockedOut);
      final AppLockProvider provider = makeProvider();

      await provider.unlock();

      expect(provider.locked, isTrue);
      expect(
        provider.message,
        'Too many attempts. Try again later or use your phone PIN.',
      );
      provider.dispose();
    });

    test('failure shows the retry message', () async {
      fake.outcomes.add(AuthOutcome.failed);
      final AppLockProvider provider = makeProvider();

      await provider.unlock();

      expect(
        provider.message,
        'Could not verify you. Please try again.',
      );
      provider.dispose();
    });

    test('notSetUp turns the lock off with a one-shot notice', () async {
      fake.outcomes.add(AuthOutcome.notSetUp);
      final AppLockProvider provider = makeProvider();

      await provider.unlock();

      expect(provider.enabled, isFalse);
      expect(provider.locked, isFalse);
      expect(await SettingsService().loadAppLockEnabled(), isFalse);
      expect(
        provider.takeNotice(),
        'App lock was turned off because your phone has no screen lock.',
      );
      expect(provider.takeNotice(), isNull);
      provider.dispose();
    });

    test('a second unlock while authenticating is ignored', () async {
      fake.outcomes.add(AuthOutcome.success);
      fake.gate = Completer<void>();
      final AppLockProvider provider = makeProvider();

      final Future<void> first = provider.unlock();
      await Future<void>.delayed(Duration.zero);
      final Future<void> second = provider.unlock();
      await Future<void>.delayed(Duration.zero);

      expect(fake.reasons.length, 1);

      fake.gate!.complete();
      await first;
      await second;
      provider.dispose();
    });

    test('unlock does nothing when not locked', () async {
      final AppLockProvider provider = makeProvider(startLocked: false);

      await provider.unlock();

      expect(fake.reasons, isEmpty);
      provider.dispose();
    });
  });

  group('AppLockProvider lifecycle', () {
    test('immediately locks after backgrounding', () {
      final AppLockProvider provider = makeProvider(
        timeout: LockTimeout.immediately,
        startLocked: false,
      );

      provider.onBackgrounded();
      final bool prompt = provider.onResumed(signedIn: true);

      expect(prompt, isTrue);
      expect(provider.locked, isTrue);
      provider.dispose();
    });

    test('one minute: 30 seconds does not lock, 70 seconds does', () {
      final AppLockProvider provider = makeProvider(startLocked: false);

      provider.onBackgrounded();
      now = now.add(const Duration(seconds: 30));
      expect(provider.onResumed(signedIn: true), isFalse);
      expect(provider.locked, isFalse);

      provider.onBackgrounded();
      now = now.add(const Duration(seconds: 70));
      expect(provider.onResumed(signedIn: true), isTrue);
      expect(provider.locked, isTrue);
      provider.dispose();
    });

    test('disabled lock never locks', () {
      final AppLockProvider provider = makeProvider(
        enabled: false,
        startLocked: false,
      );

      provider.onBackgrounded();
      now = now.add(const Duration(hours: 1));

      expect(provider.onResumed(signedIn: true), isFalse);
      expect(provider.locked, isFalse);
      provider.dispose();
    });

    test('signed out resume clears the background time', () {
      final AppLockProvider provider = makeProvider(startLocked: false);

      provider.onBackgrounded();
      now = now.add(const Duration(hours: 1));

      expect(provider.onResumed(signedIn: false), isFalse);
      expect(provider.locked, isFalse);
      // The old background time was forgotten.
      expect(provider.onResumed(signedIn: true), isFalse);
      provider.dispose();
    });

    test('backgrounding during authentication is ignored', () async {
      fake.outcomes.add(AuthOutcome.success);
      fake.gate = Completer<void>();
      final AppLockProvider provider = makeProvider();

      final Future<void> prompt = provider.unlock();
      await Future<void>.delayed(Duration.zero);
      provider.onBackgrounded();

      fake.gate!.complete();
      await prompt;

      now = now.add(const Duration(hours: 1));
      expect(provider.onResumed(signedIn: true), isFalse);
      expect(provider.locked, isFalse);
      provider.dispose();
    });

    test('resume while authenticating returns false', () async {
      fake.outcomes.add(AuthOutcome.success);
      fake.gate = Completer<void>();
      final AppLockProvider provider = makeProvider();

      final Future<void> prompt = provider.unlock();
      await Future<void>.delayed(Duration.zero);

      expect(provider.onResumed(signedIn: true), isFalse);

      fake.gate!.complete();
      await prompt;
      provider.dispose();
    });

    test('the cooldown blocks an immediate re-prompt', () async {
      fake.outcomes.add(AuthOutcome.cancelled);
      final AppLockProvider provider = makeProvider();

      await provider.unlock();
      expect(provider.locked, isTrue);

      expect(provider.onResumed(signedIn: true), isFalse);

      now = now.add(const Duration(seconds: 2));
      expect(provider.onResumed(signedIn: true), isTrue);
      provider.dispose();
    });

    test('already locked resumes with a prompt', () {
      final AppLockProvider provider = makeProvider();

      expect(provider.onResumed(signedIn: true), isTrue);
      provider.dispose();
    });

    test('a backwards clock locks', () {
      final AppLockProvider provider = makeProvider();

      provider.onBackgrounded();
      now = now.subtract(const Duration(minutes: 5));

      expect(provider.onResumed(signedIn: true), isTrue);
      expect(provider.locked, isTrue);
      provider.dispose();
    });
  });

  group('AppLockProvider.setEnabled on', () {
    test('supported success enables and persists', () async {
      fake.outcomes.add(AuthOutcome.success);
      final AppLockProvider provider = makeProvider(
        enabled: false,
        startLocked: false,
      );

      final LockChangeResult result = await provider.setEnabled(true);

      expect(result.changed, isTrue);
      expect(provider.enabled, isTrue);
      expect(await SettingsService().loadAppLockEnabled(), isTrue);
      expect(fake.reasons, <String>['Confirm to turn on App lock']);
      provider.dispose();
    });

    test('unsupported refuses with a message', () async {
      fake.supported = false;
      final AppLockProvider provider = makeProvider(
        enabled: false,
        startLocked: false,
      );

      final LockChangeResult result = await provider.setEnabled(true);

      expect(result.changed, isFalse);
      expect(
        result.message,
        'This phone does not support fingerprint, face or PIN unlock.',
      );
      expect(provider.enabled, isFalse);
      provider.dispose();
    });

    test('cancelled refuses silently', () async {
      fake.outcomes.add(AuthOutcome.cancelled);
      final AppLockProvider provider = makeProvider(
        enabled: false,
        startLocked: false,
      );

      final LockChangeResult result = await provider.setEnabled(true);

      expect(result.changed, isFalse);
      expect(result.message, isNull);
      provider.dispose();
    });

    test('notSetUp asks the user to set up a screen lock', () async {
      fake.outcomes.add(AuthOutcome.notSetUp);
      final AppLockProvider provider = makeProvider(
        enabled: false,
        startLocked: false,
      );

      final LockChangeResult result = await provider.setEnabled(true);

      expect(result.changed, isFalse);
      expect(result.message, contains('Set up a fingerprint'));
      provider.dispose();
    });

    test('verification failure does not enable', () async {
      fake.outcomes.add(AuthOutcome.failed);
      final AppLockProvider provider = makeProvider(
        enabled: false,
        startLocked: false,
      );

      final LockChangeResult result = await provider.setEnabled(true);

      expect(result.changed, isFalse);
      expect(provider.enabled, isFalse);
      provider.dispose();
    });
  });

  group('AppLockProvider.setEnabled off', () {
    test('supported success disables and persists', () async {
      fake.outcomes.add(AuthOutcome.success);
      final AppLockProvider provider = makeProvider();

      final LockChangeResult result = await provider.setEnabled(false);

      expect(result.changed, isTrue);
      expect(provider.enabled, isFalse);
      expect(await SettingsService().loadAppLockEnabled(), isFalse);
      expect(fake.reasons, <String>['Confirm to turn off App lock']);
      provider.dispose();
    });

    test('cancelled keeps the lock on', () async {
      fake.outcomes.add(AuthOutcome.cancelled);
      final AppLockProvider provider = makeProvider();

      final LockChangeResult result = await provider.setEnabled(false);

      expect(result.changed, isFalse);
      expect(provider.enabled, isTrue);
      provider.dispose();
    });

    test('no longer supported disables without a prompt', () async {
      fake.supported = false;
      final AppLockProvider provider = makeProvider();

      final LockChangeResult result = await provider.setEnabled(false);

      expect(result.changed, isTrue);
      expect(provider.enabled, isFalse);
      expect(fake.reasons, isEmpty);
      provider.dispose();
    });

    test('notSetUp lets the lock turn off', () async {
      fake.outcomes.add(AuthOutcome.notSetUp);
      final AppLockProvider provider = makeProvider();

      final LockChangeResult result = await provider.setEnabled(false);

      expect(result.changed, isTrue);
      expect(provider.enabled, isFalse);
      provider.dispose();
    });
  });

  test('setTimeout persists and notifies', () async {
    final AppLockProvider provider = makeProvider();
    int notifications = 0;
    provider.addListener(() => notifications += 1);

    final LockChangeResult result = await provider.setTimeout(
      LockTimeout.fiveMinutes,
    );

    expect(result.changed, isTrue);
    expect(provider.timeout, LockTimeout.fiveMinutes);
    expect(await SettingsService().loadLockTimeout(), LockTimeout.fiveMinutes);
    expect(notifications, 1);
    provider.dispose();
  });

  test('a late result after dispose does not throw', () async {
    fake.outcomes.add(AuthOutcome.success);
    fake.gate = Completer<void>();
    final AppLockProvider provider = makeProvider();

    final Future<void> prompt = provider.unlock();
    await Future<void>.delayed(Duration.zero);
    provider.dispose();

    fake.gate!.complete();
    await prompt;
  });
}
