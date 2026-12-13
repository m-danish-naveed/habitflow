import 'dart:math';

/// Generates and checks the six character circle join codes.
class CircleCode {
  const CircleCode._();

  /// No I, L, O, 0 or 1, so a code can be read aloud or typed from a
  /// screenshot without mistakes.
  static const String alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const int length = 6;

  static String generate([Random? random]) {
    final Random rng = random ?? Random.secure();
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < length; i++) {
      buffer.write(alphabet[rng.nextInt(alphabet.length)]);
    }

    return buffer.toString();
  }

  static String normalize(String input) {
    return input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  }

  static bool isValid(String code) {
    if (code.length != length) {
      return false;
    }
    for (int i = 0; i < code.length; i++) {
      if (!alphabet.contains(code[i])) {
        return false;
      }
    }
    return true;
  }

  static String format(String code) {
    if (code.length != length) {
      return code;
    }
    return '${code.substring(0, 3)}-${code.substring(3)}';
  }

  static String? validate(String? input) {
    final String code = normalize(input ?? '');

    if (code.length != length) {
      return 'Enter the 6-character code';
    }
    if (!isValid(code)) {
      return 'That code has invalid characters';
    }
    return null;
  }
}
