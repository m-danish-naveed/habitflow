import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/habit_service.dart';

void main() {
  group('HabitService.messageForCode', () {
    test('permission-denied', () {
      expect(
        HabitService.messageForCode('permission-denied'),
        "You don't have permission to do that.",
      );
    });

    test('unavailable', () {
      expect(
        HabitService.messageForCode('unavailable'),
        "Can't reach the server. Check your internet connection.",
      );
    });

    test('deadline-exceeded', () {
      expect(
        HabitService.messageForCode('deadline-exceeded'),
        "Can't reach the server. Check your internet connection.",
      );
    });

    test('not-found', () {
      expect(
        HabitService.messageForCode('not-found'),
        'That habit no longer exists.',
      );
    });

    test('unknown code', () {
      expect(
        HabitService.messageForCode('internal'),
        'Something went wrong. Please try again.',
      );
    });
  });
}
