import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/habit.dart';

/// A user-friendly failure: the UI shows only [message].
class HabitFailure implements Exception {
  const HabitFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// All Firestore work for habits.
/// Data lives at users/{uid}/habits/{habitId}.
class HabitService {
  HabitService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// One place that knows the habits path.
  CollectionReference<Map<String, dynamic>> _habits(String uid) {
    return _firestore.collection('users').doc(uid).collection('habits');
  }

  /// Live list of habits for one user.
  /// A stream keeps the UI in sync in real time, so no refresh button is needed.
  Stream<List<Habit>> habitsStream(String uid) {
    return _habits(uid).orderBy('createdAt').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Habit.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Creates a habit and returns its new document id.
  /// createdAt is added here, not in toMap(), because the security rule
  /// requires createdAt == request.time when the document is created.
  Future<String> addHabit(String uid, Habit habit) async {
    try {
      final DocumentReference<Map<String, dynamic>> doc = await _habits(uid)
          .add(<String, dynamic>{
            ...habit.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
          });
      return doc.id;
    } on FirebaseException catch (error) {
      throw HabitFailure(messageForCode(error.code));
    }
  }

  /// Updates the editable fields of an existing habit.
  /// createdAt is never sent because the rule requires it to stay unchanged.
  Future<void> updateHabit(String uid, Habit habit) async {
    try {
      await _habits(uid).doc(habit.id).update(habit.toMap());
    } on FirebaseException catch (error) {
      throw HabitFailure(messageForCode(error.code));
    }
  }

  /// Deletes a habit together with all of its completions.
  /// Firestore does not delete subcollections when their parent goes away, so
  /// the completions must be removed by hand. A batch allows at most 500
  /// writes, so completions go in chunks of 400 and the habit document is
  /// deleted in a final batch once every completion is gone.
  Future<void> deleteHabit(String uid, String habitId) async {
    try {
      final DocumentReference<Map<String, dynamic>> habitDoc = _habits(
        uid,
      ).doc(habitId);

      final QuerySnapshot<Map<String, dynamic>> completions = await habitDoc
          .collection('completions')
          // Deleting must see ALL completions on the server; a possibly
          // incomplete local cache could leave orphan records. Offline this
          // fails fast with the existing "Can't reach the server" message.
          .get(const GetOptions(source: Source.server));

      for (int start = 0; start < completions.docs.length; start += 400) {
        final int end = start + 400 <= completions.docs.length
            ? start + 400
            : completions.docs.length;

        final WriteBatch batch = _firestore.batch();
        for (final doc in completions.docs.sublist(start, end)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      // The habit document goes last, after all completions are gone.
      final WriteBatch finalBatch = _firestore.batch();
      finalBatch.delete(habitDoc);
      await finalBatch.commit();
    } on FirebaseException catch (error) {
      throw HabitFailure(messageForCode(error.code));
    }
  }

  /// Maps Firestore error codes to short messages a user can understand.
  static String messageForCode(String code) {
    switch (code) {
      case 'permission-denied':
        return "You don't have permission to do that.";
      case 'unavailable':
      case 'deadline-exceeded':
        return "Can't reach the server. Check your internet connection.";
      case 'not-found':
        return 'That habit no longer exists.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
