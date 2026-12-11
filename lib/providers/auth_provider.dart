import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

/// UI state for authentication: busy flag, last error and the async results.
/// Screens watch this class; it is the only auth thing they talk to.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authService);

  final AuthService _authService;

  bool _isLoading = false;

  /// True while a request is running, so buttons can show a spinner.
  bool get isLoading => _isLoading;

  String? _errorMessage;

  /// The last friendly error, or null when there is nothing to show.
  String? get errorMessage => _errorMessage;

  /// Hides an error once the user has seen it.
  void clearError() {
    if (_errorMessage == null) {
      return; // Nothing to clear, so no needless rebuild.
    }
    _errorMessage = null;
    notifyListeners();
  }

  /// Creates the account. Returns true on success.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _run(
      () => _authService.register(name: name, email: email, password: password),
    );
  }

  /// Signs the user in. Returns true on success.
  Future<bool> login({required String email, required String password}) {
    return _run(() => _authService.login(email: email, password: password));
  }

  /// Sends the reset email. Returns true when Firebase accepted it.
  Future<bool> sendPasswordReset(String email) {
    return _run(() => _authService.sendPasswordReset(email));
  }

  /// Signs out; no loading flag because sign-out is immediate.
  Future<void> logout() async {
    try {
      await _authService.logout();
      _errorMessage = null;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
    }
    notifyListeners();
  }

  /// One shared path for every request that needs loading + error handling.
  /// Returns a bool so a screen can navigate on success or show the error.
  Future<bool> _run(Future<void> Function() action) async {
    // A second tap while a request is in flight is ignored.
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners(); // Show the spinner and hide the old error.

    try {
      await action();
      return true;
    } on AuthFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (_) {
      // Anything unexpected still becomes a message the UI can show.
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners(); // Stop the spinner and show the result.
    }
  }
}
