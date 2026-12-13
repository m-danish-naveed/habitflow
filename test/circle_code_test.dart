import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/circle_code.dart';

void main() {
  group('CircleCode.alphabet', () {
    test('has 31 characters and no look-alikes', () {
      expect(CircleCode.alphabet.length, 31);
      for (final String character in <String>['I', 'L', 'O', '0', '1']) {
        expect(CircleCode.alphabet.contains(character), isFalse);
      }
    });
  });

  group('CircleCode.generate', () {
    test('returns six valid characters', () {
      final String code = CircleCode.generate(Random(42));

      expect(code.length, 6);
      expect(CircleCode.isValid(code), isTrue);
    });

    test('is deterministic for the same seed', () {
      expect(
        CircleCode.generate(Random(42)),
        CircleCode.generate(Random(42)),
      );
    });
  });

  group('CircleCode.normalize', () {
    test('removes hyphens, spaces and lowercases', () {
      expect(CircleCode.normalize('abc-234'), 'ABC234');
      expect(CircleCode.normalize(' abc 234 '), 'ABC234');
    });
  });

  group('CircleCode.isValid', () {
    test('accepts only strict six character codes', () {
      expect(CircleCode.isValid('ABC234'), isTrue);
      expect(CircleCode.isValid('abc234'), isFalse);
      expect(CircleCode.isValid('ABC23'), isFalse);
      expect(CircleCode.isValid('ABC2345'), isFalse);
      expect(CircleCode.isValid('ABCI23'), isFalse);
      expect(CircleCode.isValid(''), isFalse);
    });
  });

  group('CircleCode.format', () {
    test('adds a dash for six characters', () {
      expect(CircleCode.format('ABC234'), 'ABC-234');
    });

    test('returns other lengths unchanged', () {
      expect(CircleCode.format('AB'), 'AB');
    });
  });

  group('CircleCode.validate', () {
    test('rejects missing, short and invalid codes', () {
      expect(CircleCode.validate(null), 'Enter the 6-character code');
      expect(CircleCode.validate('abc'), 'Enter the 6-character code');
      expect(
        CircleCode.validate('ABCI23'),
        'That code has invalid characters',
      );
    });

    test('accepts a normalized code', () {
      expect(CircleCode.validate('abc-234'), isNull);
    });
  });
}
