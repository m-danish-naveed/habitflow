import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

/// A user-friendly failure: the UI shows only [message].
/// Wrapping Firebase errors here keeps Firebase types out of the screens.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The only place in the app that talks to Firebase Auth and Firestore.
class AuthService {
  // Firebase instances are injectable so tests can pass fakes later.
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Emits a user on sign-in and null on sign-out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// The signed-in user right now, or null.
  User? get currentUser => _auth.currentUser;

  /// Creates the account, sets its display name, then saves the profile.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final String trimmedName = name.trim();
    final String trimmedEmail = email.trim();

    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          );

      final User? user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          'Could not create your account. Please try again.',
        );
      }

      // The name is shown across the app and stored by Firebase too.
      await user.updateDisplayName(trimmedName);

      // set() writes to users/{uid} using the uid as the document ID.
      // FieldValue.serverTimestamp() lets Firestore stamp the time.
      await _firestore.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'displayName': trimmedName,
          'email': trimmedEmail,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    } on FirebaseException {
      // The account was already created, so it stays; only the profile failed.
      throw const AuthFailure(
        'Could not save your profile. Please try again.',
      );
    }
  }

  /// Updates the display name in Firestore first (the UI's source of truth),
  /// then in the Firebase Auth profile as a best effort.
  Future<void> updateDisplayName(String uid, String name) async {
    final String trimmedName = name.trim();

    try {
      // update(), not set(): email and createdAt must stay untouched, because
      // the security rule checks that createdAt never changes.
      await _firestore.collection('users').doc(uid).update(<String, dynamic>{
        'displayName': trimmedName,
      });
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable' ||
          error.code == 'deadline-exceeded') {
        throw const AuthFailure(
          'No internet connection. Check your network and try again.',
        );
      }
      throw const AuthFailure(
        'Could not update your name. Please try again.',
      );
    }

    try {
      // Best effort only: the app reads the name from Firestore.
      await _auth.currentUser?.updateDisplayName(trimmedName);
    } catch (_) {
      // Ignored on purpose so a failed Auth update cannot undo the change.
    }
  }

  /// Signs in an existing user.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  /// Signs the current user out.
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  /// Emails a password-reset link to the given address.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  /// Live profile for one user; emits null when the document is missing.
  /// Errors from the stream reach whoever listens to it.
  Stream<AppUser?> userProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        return null;
      }
      return AppUser.fromMap(uid, data);
    });
  }

  /// Maps Firebase Auth error codes to short messages a user can understand.
  String _messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
