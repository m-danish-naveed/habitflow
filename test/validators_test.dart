import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('empty email is rejected', () {
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email(null), 'Email is required');
    });

    test('invalid email is rejected', () {
      expect(Validators.email('abc'), 'Enter a valid email address');
    });

    test('valid email passes', () {
      expect(Validators.email('a@b.com'), isNull);
    });
  });

  group('Validators.password', () {
    test('short password is rejected', () {
      expect(
        Validators.password('123'),
        'Password must be at least 6 characters',
      );
    });

    test('valid password passes', () {
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('matching passwords pass', () {
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });

    test('non-matching passwords are rejected', () {
      expect(
        Validators.confirmPassword('123456', '654321'),
        'Passwords do not match',
      );
    });
  });

  group('Validators.name', () {
    test('name that is too short is rejected', () {
      expect(
        Validators.name('A'),
        'Name must be at least 2 characters',
      );
    });
  });
}
