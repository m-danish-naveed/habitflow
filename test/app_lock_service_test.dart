import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/app_lock_service.dart';

void main() {
  group('AppLockService.outcomeForCode lockouts', () {
    test('maps lockout codes', () {
      for (final String code in <String>[
        'LockedOut',
        'PermanentlyLockedOut',
        'temporaryLockout',
        'biometricLockout',
      ]) {
        expect(
          AppLockService.outcomeForCode(code),
          AuthOutcome.lockedOut,
          reason: code,
        );
      }
    });
  });

  group('AppLockService.outcomeForCode not set up', () {
    test('maps missing hardware or credentials', () {
      for (final String code in <String>[
        'NotEnrolled',
        'PasscodeNotSet',
        'noCredentialsSet',
        'NotAvailable',
        'noBiometricHardware',
        'noBiometricsEnrolled',
      ]) {
        expect(
          AppLockService.outcomeForCode(code),
          AuthOutcome.notSetUp,
          reason: code,
        );
      }
    });
  });

  group('AppLockService.outcomeForCode cancelled', () {
    test('maps cancellation codes', () {
      for (final String code in <String>[
        'userCanceled',
        'systemCanceled',
        'timeout',
        'authInProgress',
      ]) {
        expect(
          AppLockService.outcomeForCode(code),
          AuthOutcome.cancelled,
          reason: code,
        );
      }
    });

    test('uiUnavailable is a generic failure', () {
      expect(
        AppLockService.outcomeForCode('uiUnavailable'),
        AuthOutcome.failed,
      );
    });
  });

  group('AppLockService.outcomeForCode unknown', () {
    test('unknown and empty codes fail', () {
      expect(AppLockService.outcomeForCode('somethingElse'), AuthOutcome.failed);
      expect(AppLockService.outcomeForCode(''), AuthOutcome.failed);
    });
  });
}
