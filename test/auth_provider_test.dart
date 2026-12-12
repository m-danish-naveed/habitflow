import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/app_user.dart';
import 'package:habitflow/providers/auth_provider.dart';
import 'package:habitflow/services/auth_service.dart';

/// Stand-in service: no Firebase needed. `implements` (not `extends`) means
/// every real member must be provided here.
class FakeAuthService implements AuthService {
  bool shouldFail = false;
  String failMessage = 'Fake failure';

  /// When set, calls wait for this Completer so a test can inspect `isLoading`.
  Completer<void>? gate;

  int loginCalls = 0;

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  User? get currentUser => null;

  @override
  Stream<AppUser?> userProfile(String uid) => const Stream<AppUser?>.empty();

  Future<void> _maybeFail() async {
    if (gate != null) {
      await gate!.future;
    }
    if (shouldFail) {
      throw AuthFailure(failMessage);
    }
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _maybeFail();
  }

  @override
  Future<void> login({required String email, required String password}) {
    loginCalls++;
    return _maybeFail();
  }

  @override
  Future<void> logout() {
    return _maybeFail();
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _maybeFail();
  }

  @override
  Future<void> updateDisplayName(String uid, String name) {
    return _maybeFail();
  }
}

/// Service whose login throws something that is not an AuthFailure.
class UnexpectedErrorAuthService extends FakeAuthService {
  @override
  Future<void> login({required String email, required String password}) async {
    throw StateError('boom');
  }
}

void main() {
  group('AuthProvider.login', () {
    test('success returns true and leaves no error', () async {
      final AuthProvider provider = AuthProvider(FakeAuthService());

      final bool ok = await provider.login(
        email: 'a@b.com',
        password: '123456',
      );

      expect(ok, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.isLoading, isFalse);
    });

    test('failure returns false with the AuthFailure message', () async {
      final FakeAuthService fake = FakeAuthService()
        ..shouldFail = true
        ..failMessage = 'Incorrect email or password.';
      final AuthProvider provider = AuthProvider(fake);

      final bool ok = await provider.login(
        email: 'a@b.com',
        password: 'wrong',
      );

      expect(ok, isFalse);
      expect(provider.errorMessage, 'Incorrect email or password.');
      expect(provider.isLoading, isFalse);
    });

    test('isLoading is true while the action is running', () async {
      final FakeAuthService fake = FakeAuthService()
        ..gate = Completer<void>();
      final AuthProvider provider = AuthProvider(fake);

      final Future<bool> running = provider.login(
        email: 'a@b.com',
        password: '123456',
      );

      // Let the async call start, then check before it is allowed to finish.
      await Future<void>.delayed(Duration.zero);
      expect(provider.isLoading, isTrue);

      fake.gate!.complete();
      expect(await running, isTrue);
      expect(provider.isLoading, isFalse);
    });

    test('a second call while loading returns false and is ignored', () async {
      final FakeAuthService fake = FakeAuthService()
        ..gate = Completer<void>();
      final AuthProvider provider = AuthProvider(fake);

      final Future<bool> first = provider.login(
        email: 'a@b.com',
        password: '123456',
      );
      final bool second = await provider.login(
        email: 'a@b.com',
        password: '123456',
      );

      expect(second, isFalse);
      expect(fake.loginCalls, 1);

      fake.gate!.complete();
      await first;
    });
  });

  group('AuthProvider.clearError', () {
    test('clears a stored error message', () async {
      final AuthProvider provider = AuthProvider(
        FakeAuthService()..shouldFail = true,
      );

      await provider.login(email: 'a@b.com', password: '123456');
      expect(provider.errorMessage, isNotNull);

      provider.clearError();
      expect(provider.errorMessage, isNull);
    });
  });

  group('AuthProvider unexpected errors', () {
    test('a non-AuthFailure exception becomes the generic message', () async {
      final AuthProvider provider = AuthProvider(UnexpectedErrorAuthService());

      final bool ok = await provider.login(
        email: 'a@b.com',
        password: '123456',
      );

      expect(ok, isFalse);
      expect(provider.errorMessage, 'Something went wrong. Please try again.');
      expect(provider.isLoading, isFalse);
    });
  });
}
