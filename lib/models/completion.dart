import 'package:cloud_firestore/cloud_firestore.dart';

/// One day's completion for a habit, stored at
/// users/{uid}/habits/{habitId}/completions/{yyyy-MM-dd}.
class Completion {
  const Completion({
    required this.id,
    required this.completionDate,
    required this.isCompleted,
    required this.createdAt,
  });

  /// The date key, which is also the document ID.
  final String id;
  final String completionDate;
  final bool isCompleted;
  final DateTime createdAt;

  /// Only the fields the user controls are written.
  /// id is the document ID, and createdAt comes from the service using
  /// FieldValue.serverTimestamp(), so neither belongs in the map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'completionDate': completionDate,
      'isCompleted': isCompleted,
    };
  }

  /// Reads a completion document defensively.
  factory Completion.fromMap(String id, Map<String, dynamic> map) {
    final dynamic rawCreatedAt = map['createdAt'];

    return Completion(
      id: id,
      // The document ID is the date, so it is a safe fallback.
      completionDate: map['completionDate'] as String? ?? id,
      isCompleted: map['isCompleted'] as bool? ?? true,
      // A server timestamp is null for a moment after the write.
      createdAt: rawCreatedAt is Timestamp
          ? rawCreatedAt.toDate()
          : DateTime.now(),
    );
  }
}
