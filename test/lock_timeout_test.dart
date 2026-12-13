import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/lock_timeout.dart';

void main() {
  group('LockTimeout values', () {
    test('durations and labels', () {
      expect(LockTimeout.immediately.duration, Duration.zero);
      expect(LockTimeout.oneMinute.duration, const Duration(minutes: 1));
      expect(LockTimeout.fiveMinutes.duration, const Duration(minutes: 5));

      expect(LockTimeout.immediately.label, 'Immediately');
      expect(LockTimeout.oneMinute.label, '1 minute');
      expect(LockTimeout.fiveMinutes.label, '5 minutes');
    });

    test('storage values are the enum names', () {
      expect(LockTimeout.immediately.storageValue, 'immediately');
      expect(LockTimeout.oneMinute.storageValue, 'oneMinute');
      expect(LockTimeout.fiveMinutes.storageValue, 'fiveMinutes');
    });
  });

  group('parseLockTimeout', () {
    test('reads every stored value', () {
      expect(parseLockTimeout('immediately'), LockTimeout.immediately);
      expect(parseLockTimeout('oneMinute'), LockTimeout.oneMinute);
      expect(parseLockTimeout('fiveMinutes'), LockTimeout.fiveMinutes);
    });

    test('falls back to one minute for null and junk', () {
      expect(parseLockTimeout(null), LockTimeout.oneMinute);
      expect(parseLockTimeout('banana'), LockTimeout.oneMinute);
    });
  });

  group('AppLockPolicy.shouldLock', () {
    final DateTime now = DateTime(2026, 12, 12, 10);

    test('no background time never locks', () {
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: null,
          now: now,
          timeout: const Duration(minutes: 1),
        ),
        isFalse,
      );
    });

    test('immediately locks even with no elapsed time', () {
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now,
          now: now,
          timeout: Duration.zero,
        ),
        isTrue,
      );
    });

    test('one minute boundary', () {
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now.subtract(const Duration(seconds: 59)),
          now: now,
          timeout: const Duration(minutes: 1),
        ),
        isFalse,
      );
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now.subtract(const Duration(seconds: 60)),
          now: now,
          timeout: const Duration(minutes: 1),
        ),
        isTrue,
      );
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now.subtract(const Duration(seconds: 61)),
          now: now,
          timeout: const Duration(minutes: 1),
        ),
        isTrue,
      );
    });

    test('five minute boundary', () {
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now.subtract(const Duration(minutes: 4)),
          now: now,
          timeout: const Duration(minutes: 5),
        ),
        isFalse,
      );
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now.subtract(const Duration(minutes: 5)),
          now: now,
          timeout: const Duration(minutes: 5),
        ),
        isTrue,
      );
    });

    test('a backwards clock fails safe', () {
      expect(
        AppLockPolicy.shouldLock(
          backgroundedAt: now.add(const Duration(minutes: 1)),
          now: now,
          timeout: const Duration(minutes: 1),
        ),
        isTrue,
      );
    });
  });
}
