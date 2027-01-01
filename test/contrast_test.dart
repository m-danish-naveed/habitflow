import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/contrast.dart';

void main() {
  group('contrastRatio', () {
    test('black against white is the maximum 21.0', () {
      expect(
        contrastRatio(
          const Color(0xFF000000).toARGB32(),
          const Color(0xFFFFFFFF).toARGB32(),
        ),
        closeTo(21.0, 0.01),
      );
    });

    test('identical colours give 1.0', () {
      const int ink = 0xFF1C2823;
      expect(contrastRatio(ink, ink), closeTo(1.0, 0.001));
    });

    test('#767676 on white is about 4.54', () {
      expect(
        contrastRatio(0xFF767676, 0xFFFFFFFF),
        closeTo(4.54, 0.05),
      );
    });

    test('argument order does not matter', () {
      expect(
        contrastRatio(0xFFC4472B, 0xFFF7F3EC),
        closeTo(contrastRatio(0xFFF7F3EC, 0xFFC4472B), 0.0001),
      );
    });
  });
}
