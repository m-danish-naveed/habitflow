import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/completion.dart';
import 'habit_service.dart';

/// A user-friendly failure for completion operations.
class CompletionFailure implements Exception {
  const CompletionFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// All Firestore work for daily completions.
/// Data lives at users/{uid}/habits/{habitId}/completions/{yyyy-MM-dd}.
class CompletionService {
  CompletionService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// One place that knows the completions path.
  CollectionReference<Map<String, dynamic>> _completions(
    String uid,
    String habitId,
  ) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('habits')
        .doc(habitId)
        .collection('completions');
  }

  /// Live set of completed date keys for one habit.
  /// Only the last 90 days are loaded to protect the free read quota, and a
  /// range on a single field needs no composite index.
  Stream<Set<String>> completedDatesStream(
    String uid,
    String habitId,
    String fromKey,
  ) {
    return _completions(uid, habitId)
        .where('completionDate', isGreaterThanOrEqualTo: fromKey)
        .snapshots()
        .map((snapshot) {
          final Set<String> keys = <String>{};
          for (final doc in snapshot.docs) {
            final Completion completion = Completion.fromMap(
              doc.id,
              doc.data(),
            );
            if (completion.isCompleted) {
              keys.add(completion.id);
            }
          }
          return keys;
        });
  }

  /// Marks a day as done.
  /// The document ID is the date, so ticking the same day twice rewrites the
  /// same document and duplicates are impossible. createdAt must be the
  /// server time because the security rule requires request.time.
  Future<void> markCompleted(
    String uid,
    String habitId,
    String dateKey,
  ) async {
    try {
      final Completion completion = Completion(
        id: dateKey,
        completionDate: dateKey,
        isCompleted: true,
        createdAt: DateTime.now(),
      );

      await _completions(uid, habitId).doc(dateKey).set(<String, dynamic>{
        ...completion.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      // Reuse the habit messages so the wording lives in one place.
      throw CompletionFailure(HabitService.messageForCode(error.code));
    }
  }

  /// Removes the completion for a day.
  Future<void> unmarkCompleted(
    String uid,
    String habitId,
    String dateKey,
  ) async {
    try {
      await _completions(uid, habitId).doc(dateKey).delete();
    } on FirebaseException catch (error) {
      throw CompletionFailure(HabitService.messageForCode(error.code));
    }
  }
}
