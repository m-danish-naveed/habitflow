import 'package:cloud_firestore/cloud_firestore.dart';

/// A user profile, stored in Firestore at users/{uid}.
/// Immutable: every field is final.
class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.createdAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final DateTime createdAt;

  /// The data written inside the users/{uid} document.
  /// uid is left out because it is already the document ID.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'displayName': displayName,
      'email': email,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Reads a users/{uid} document back into an AppUser.
  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    final dynamic rawCreatedAt = map['createdAt'];

    // A server timestamp is null for a moment after the write,
    // so fall back to "now" instead of crashing.
    final DateTime createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : DateTime.now();

    return AppUser(
      uid: uid,
      displayName: map['displayName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      createdAt: createdAt,
    );
  }
}
