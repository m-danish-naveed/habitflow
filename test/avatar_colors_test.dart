import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/theme/app_colors.dart';
import 'package:habitflow/utils/avatar_colors.dart';

void main() {
  group('AvatarColors.indexFor', () {
    test('is stable for the same name', () {
      final int first = AvatarColors.indexFor('Ali Naveed', 6);
      final int second = AvatarColors.indexFor('Ali Naveed', 6);
      expect(first, second);
      // Trimming and case do not change the colour.
      expect(AvatarColors.indexFor('  ali naveed  ', 6), first);
    });

    test('always stays in range', () {
      for (final String name in <String>[
        'Ali',
        'Sara',
        'M Danish Naveed',
        'Hamza',
        'Ayesha',
        'Zainab',
      ]) {
        final int index = AvatarColors.indexFor(name, 6);
        expect(index, inInclusiveRange(0, 5));
      }
    });

    test('empty names use the first colour', () {
      expect(AvatarColors.indexFor('', 6), 0);
      expect(AvatarColors.indexFor('   ', 6), 0);
    });
  });

  group('AvatarColors.initial', () {
    test('takes the first letter uppercased', () {
      expect(AvatarColors.initial('ali'), 'A');
      expect(AvatarColors.initial('  sara'), 'S');
    });

    test('empty or blank names use a question mark', () {
      expect(AvatarColors.initial(''), '?');
      expect(AvatarColors.initial('   '), '?');
    });

    test('emoji names do not crash', () {
      expect(AvatarColors.initial('🐱 Max'), isNotEmpty);
    });
  });

  test('colorFor returns a palette colour', () {
    expect(AvatarColors.colorFor('Ali'), isIn(AvatarPalette.colors));
    expect(AvatarColors.colorFor(''), AvatarPalette.colors.first);
  });
}
