import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/app_user.dart';
import 'package:habitflow/providers/profile_provider.dart';
import 'package:habitflow/services/auth_service.dart';

/// Stand-in service: no Firebase needed.
class FakeAuthService implements AuthService {
  final StreamController<AppUser?> profileController =
      StreamController<AppUser?>.broadcast();
  final List<String> updatedNames = <String>[];

  bool shouldFail = false;

  /// When set, updateDisplayName waits for it before finishing.
  Completer<void>? gate;

  @override
  Stream<AppUser?> userProfile(String uid) => profileController.stream;

  @override
  Future<void> updateDisplayName(String uid, String name) async {
    if (gate != null) {
      await gate!.future;
    }
    if (shouldFail) {
      throw const AuthFailure('fail');
    }
    updatedNames.add('$uid|$name');
  }

  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  User? get currentUser => null;

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> login({required String email, required String password}) async {}

  @override
  Future<void> logout() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}
}

/// Only displayName is used by the provider, so the rest is not needed.
class FakeUser implements User {
  FakeUser(this.displayName);

  @override
  final String? displayName;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeAuthService fake;
  late ProfileProvider provider;

  setUp(() {
    fake = FakeAuthService();
    provider = ProfileProvider(fake);
  });

  tearDown(() async {
    provider.dispose();
    await fake.profileController.close();
  });

  AppUser makeUser({String name = 'Profile Name'}) => AppUser(
    uid: 'u1',
    displayName: name,
    email: 'test@example.com',
    createdAt: DateTime(2026, 12, 1),
  );

  group('ProfileProvider.updateUser', () {
    test('a pushed AppUser becomes the profile', () async {
      provider.updateUser('u1');

      fake.profileController.add(makeUser());
      await Future<void>.delayed(Duration.zero);

      expect(provider.profile?.displayName, 'Profile Name');
    });

    test('logging out clears the profile', () async {
      provider.updateUser('u1');
      fake.profileController.add(makeUser());
      await Future<void>.delayed(Duration.zero);
      expect(provider.profile, isNotNull);

      provider.updateUser(null);

      expect(provider.profile, isNull);
    });
  });

  group('ProfileProvider.displayName', () {
    test('prefers the profile name, then the Auth name, then empty', () async {
      final User authUser = FakeUser('Auth Name');

      expect(provider.displayName(authUser), 'Auth Name');
      expect(provider.displayName(null), '');

      provider.updateUser('u1');
      fake.profileController.add(makeUser(name: 'Firestore Name'));
      await Future<void>.delayed(Duration.zero);

      expect(provider.displayName(authUser), 'Firestore Name');
    });

    test('firstName returns the first word', () {
      expect(provider.firstName(FakeUser('Danish Naveed')), 'Danish');
      expect(provider.firstName(null), '');
    });
  });

  group('ProfileProvider.updateName', () {
    test('success returns true and records the call', () async {
      provider.updateUser('u1');

      final bool ok = await provider.updateName('New Name');

      expect(ok, isTrue);
      expect(fake.updatedNames, <String>['u1|New Name']);
    });

    test('a one character name fails validation without calling the service',
        () async {
      provider.updateUser('u1');

      final bool ok = await provider.updateName('A');

      expect(ok, isFalse);
      expect(provider.errorMessage, 'Name must be at least 2 characters');
      expect(fake.updatedNames, isEmpty);
    });

    test('a service failure returns false and sets errorMessage', () async {
      provider.updateUser('u1');
      fake.shouldFail = true;

      final bool ok = await provider.updateName('New Name');

      expect(ok, isFalse);
      expect(provider.errorMessage, 'fail');
    });

    test('a second call while saving returns false', () async {
      provider.updateUser('u1');
      fake.gate = Completer<void>();

      final Future<bool> first = provider.updateName('New Name');
      final bool second = await provider.updateName('Other Name');

      expect(second, isFalse);

      fake.gate!.complete();
      expect(await first, isTrue);
      expect(fake.updatedNames, <String>['u1|New Name']);
    });

    test('with no user it returns false', () async {
      expect(await provider.updateName('New Name'), isFalse);
    });
  });
}
