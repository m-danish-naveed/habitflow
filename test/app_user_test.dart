import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/app_user.dart';

void main() {
  final DateTime createdAt = DateTime(2026, 1, 2, 3, 4, 5);

  AppUser buildUser() => AppUser(
    uid: 'uid-1',
    displayName: 'Test User',
    email: 'test@example.com',
    createdAt: createdAt,
  );

  group('AppUser.toMap', () {
    test('contains displayName, email and a Timestamp createdAt', () {
      final Map<String, dynamic> map = buildUser().toMap();

      expect(map['displayName'], 'Test User');
      expect(map['email'], 'test@example.com');
      expect(map['createdAt'], isA<Timestamp>());
      expect((map['createdAt'] as Timestamp).toDate(), createdAt);
    });

    test('does not store the uid inside the document', () {
      expect(buildUser().toMap().containsKey('uid'), isFalse);
    });
  });

  group('AppUser.fromMap', () {
    test('restores the same values', () {
      final AppUser user = AppUser.fromMap('uid-1', buildUser().toMap());

      expect(user.uid, 'uid-1');
      expect(user.displayName, 'Test User');
      expect(user.email, 'test@example.com');
      expect(user.createdAt, createdAt);
    });

    test('null createdAt does not crash', () {
      final AppUser user = AppUser.fromMap('uid-2', <String, dynamic>{
        'displayName': 'No Date',
        'email': 'nodate@example.com',
        'createdAt': null,
      });

      expect(user.createdAt, isA<DateTime>());
    });
  });
}
