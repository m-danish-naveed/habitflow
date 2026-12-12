import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/completion.dart';

void main() {
  final DateTime createdAt = DateTime(2026, 12, 12, 9, 30);

  Completion buildCompletion() => Completion(
    id: '2026-12-12',
    completionDate: '2026-12-12',
    isCompleted: true,
    createdAt: createdAt,
  );

  group('Completion.toMap', () {
    test('contains exactly completionDate and isCompleted', () {
      final Map<String, dynamic> map = buildCompletion().toMap();

      expect(map.keys.toSet(), <String>{'completionDate', 'isCompleted'});
      expect(map['completionDate'], '2026-12-12');
      expect(map['isCompleted'], true);
    });
  });

  group('Completion.fromMap', () {
    test('restores the stored values', () {
      final Completion completion = Completion.fromMap(
        '2026-12-12',
        <String, dynamic>{
          'completionDate': '2026-12-12',
          'isCompleted': false,
          'createdAt': Timestamp.fromDate(createdAt),
        },
      );

      expect(completion.id, '2026-12-12');
      expect(completion.completionDate, '2026-12-12');
      expect(completion.isCompleted, false);
      expect(completion.createdAt, createdAt);
    });

    test('an empty map does not crash and uses the id and true', () {
      final Completion completion = Completion.fromMap(
        '2026-12-13',
        <String, dynamic>{},
      );

      expect(completion.completionDate, '2026-12-13');
      expect(completion.isCompleted, isTrue);
      expect(completion.createdAt, isA<DateTime>());
    });

    test('null createdAt does not crash', () {
      final Completion completion = Completion.fromMap(
        '2026-12-14',
        <String, dynamic>{'createdAt': null},
      );

      expect(completion.createdAt, isA<DateTime>());
    });
  });
}
