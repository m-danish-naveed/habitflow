import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// What came out of an authentication attempt.
enum AuthOutcome { success, cancelled, notSetUp, lockedOut, failed }

/// Thin wrapper around local_auth.
class AppLockService {
  AppLockService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// Pure mapping of plugin error codes, for both plugin generations.
  static AuthOutcome outcomeForCode(String code) {
    final String normalized = code
        .toLowerCase()
        .replaceAll(RegExp('[^a-z]'), '');

    if (normalized.contains('lockedout') || normalized.contains('lockout')) {
      return AuthOutcome.lockedOut;
    }
    if (normalized.contains('notenrolled') ||
        normalized.contains('passcodenotset') ||
        normalized.contains('nocredentials') ||
        normalized.contains('notavailable') ||
        normalized.contains('nohardware') ||
        normalized.contains('nobiometric')) {
      return AuthOutcome.notSetUp;
    }
    if (normalized.contains('cancel') ||
        normalized.contains('timeout') ||
        normalized.contains('authinprogress')) {
      return AuthOutcome.cancelled;
    }
    return AuthOutcome.failed;
  }

  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<AuthOutcome> authenticate(String reason) async {
    final String localizedReason = reason.trim().isEmpty
        ? 'Unlock HabitFlow'
        : reason;

    try {
      final bool ok = await _auth.authenticate(
        localizedReason: localizedReason,
        // Device credentials (PIN, pattern, password) must be allowed too.
        biometricOnly: false,
        // Keep the prompt alive when the system UI backgrounds the app.
        persistAcrossBackgrounding: true,
      );
      if (ok) {
        return AuthOutcome.success;
      }
      // Older plugin versions return false for cancel or failure, and a
      // cancelled prompt is the most likely reason.
      return AuthOutcome.cancelled;
    } on LocalAuthException catch (error) {
      return outcomeForCode(error.code.name);
    } on PlatformException catch (error) {
      return outcomeForCode(error.code);
    } catch (_) {
      return AuthOutcome.failed;
    }
  }
}
