/// How long the app may stay in the background before it locks.
enum LockTimeout { immediately, oneMinute, fiveMinutes }

extension LockTimeoutInfo on LockTimeout {
  Duration get duration => switch (this) {
    LockTimeout.immediately => Duration.zero,
    LockTimeout.oneMinute => const Duration(minutes: 1),
    LockTimeout.fiveMinutes => const Duration(minutes: 5),
  };

  String get label => switch (this) {
    LockTimeout.immediately => 'Immediately',
    LockTimeout.oneMinute => '1 minute',
    LockTimeout.fiveMinutes => '5 minutes',
  };

  String get storageValue => name;
}

/// Anything unknown falls back to one minute: long enough not to nag on every
/// brief switch, short enough to protect a left-behind phone.
LockTimeout parseLockTimeout(String? value) {
  for (final LockTimeout option in LockTimeout.values) {
    if (option.storageValue == value) {
      return option;
    }
  }
  return LockTimeout.oneMinute;
}

class AppLockPolicy {
  const AppLockPolicy._();

  static bool shouldLock({
    required DateTime? backgroundedAt,
    required DateTime now,
    required Duration timeout,
  }) {
    if (backgroundedAt == null) {
      return false;
    }

    final Duration elapsed = now.difference(backgroundedAt);
    if (elapsed.isNegative) {
      // The phone clock moved backwards: fail safe and lock.
      return true;
    }
    return elapsed >= timeout;
  }
}
