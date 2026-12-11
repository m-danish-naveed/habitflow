/// Pure validation helpers for form fields.
/// This file has no Flutter imports, so it can be unit-tested on its own.
class Validators {
  const Validators._();

  // Simple email shape: text, "@", domain, dot, ending. Good enough for forms.
  static final RegExp _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w-]+$');

  /// Fails when the value is null or blank after trimming.
  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Requires a name with at least two characters after trimming.
  static String? name(String? value) {
    final String? missing = required(value, 'Name');
    if (missing != null) {
      return missing;
    }
    if (value!.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  /// Requires a non-empty value that looks like an email address.
  static String? email(String? value) {
    final String? missing = required(value, 'Email');
    if (missing != null) {
      return missing;
    }
    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Requires at least six characters, matching Firebase's minimum.
  static String? password(String? value) {
    final String? missing = required(value, 'Password');
    if (missing != null) {
      return missing;
    }
    // Not trimmed on purpose: spaces are allowed inside a password.
    if (value!.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Requires the confirmation to match the original password.
  static String? confirmPassword(String? value, String? original) {
    final String? missing = required(value, 'Confirm password');
    if (missing != null) {
      return missing;
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }
}
