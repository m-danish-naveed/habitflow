import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';

/// Profile state for the signed-in user, plus display-name editing.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._authService);

  final AuthService _authService;

  StreamSubscription<AppUser?>? _subscription;
  String? _uid;
  AppUser? _profile;
  bool _isSaving = false;
  String? _errorMessage;

  AppUser? get profile => _profile;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  /// Follows the signed-in user and clears the profile on logout.
  void updateUser(String? uid) {
    if (uid == _uid) {
      return; // Same user: nothing to reload.
    }

    _subscription?.cancel();
    _subscription = null;
    _uid = uid;

    if (uid == null) {
      _profile = null;
      _errorMessage = null;
      return;
    }

    // No notifyListeners() in this method: it runs from
    // ChangeNotifierProxyProvider.update while the widget tree is building.
    // The stream callbacks notify instead.
    _subscription = _authService.userProfile(uid).listen(
      (AppUser? profile) {
        _profile = profile;
        notifyListeners();
      },
      onError: (Object error) {
        // Keep the old profile; just let listeners rebuild.
        notifyListeners();
      },
    );
  }

  /// Firestore name first, then the Firebase Auth name, then empty.
  String displayName(User? authUser) {
    final String fromProfile = _profile?.displayName.trim() ?? '';
    if (fromProfile.isNotEmpty) {
      return fromProfile;
    }
    return authUser?.displayName?.trim() ?? '';
  }

  String firstName(User? authUser) {
    final String name = displayName(authUser).trim();
    if (name.isEmpty) {
      return '';
    }
    return name.split(' ').first;
  }

  /// Saves a new display name. Returns true on success so the sheet can close.
  Future<bool> updateName(String name) async {
    final String? uid = _uid;

    if (uid == null || _isSaving) {
      return false;
    }

    // Validate before touching the network so a typo costs nothing.
    final String? validation = Validators.name(name);
    if (validation != null) {
      _errorMessage = validation;
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.updateDisplayName(uid, name);
      return true;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
