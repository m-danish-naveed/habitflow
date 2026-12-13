import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_stats.dart';
import '../utils/circle_code.dart';
import 'habit_service.dart';

/// A user-friendly failure for circle operations.
class CircleFailure implements Exception {
  const CircleFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// All Firestore work for circles and their members.
class CircleService {
  CircleService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// The free-plan friendly limit used by the UI.
  static const int maxCirclesPerUser = 5;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _circles {
    return _firestore.collection('circles');
  }

  CollectionReference<Map<String, dynamic>> _members(String circleId) {
    return _circles.doc(circleId).collection('members');
  }

  /// Circles the user belongs to.
  /// Sorted in Dart because array-contains + orderBy would need a composite
  /// index; the security rule only allows listing your own circles.
  Stream<List<Circle>> myCirclesStream(String uid) {
    return _circles
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          final List<Circle> circles = snapshot.docs
              .map((doc) => Circle.fromMap(doc.id, doc.data()))
              .toList()
            ..sort((a, b) {
              final int byDate = a.createdAt.compareTo(b.createdAt);
              if (byDate != 0) {
                return byDate;
              }
              return a.id.compareTo(b.id);
            });
          return circles;
        });
  }

  /// Members of one circle, used for the leaderboard.
  Stream<List<CircleMember>> membersStream(String circleId) {
    return _members(circleId).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => CircleMember.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Creates a circle and returns its join code.
  Future<String> createCircle({
    required String uid,
    required String name,
    required MemberStats stats,
  }) async {
    final String trimmedName = name.trim();
    final String? validation = Circle.validateName(trimmedName);
    if (validation != null) {
      throw CircleFailure(validation);
    }

    try {
      // Try a few codes in case one is already taken.
      for (int attempt = 0; attempt < 5; attempt++) {
        final String code = CircleCode.generate();
        final DocumentSnapshot<Map<String, dynamic>> existing = await _circles
            .doc(code)
            .get();
        if (existing.exists) {
          continue;
        }

        // One batch keeps the circle and its first member together; the member
        // rule uses getAfter() to see the newly created circle.
        final WriteBatch batch = _firestore.batch();
        batch.set(_circles.doc(code), <String, dynamic>{
          ...Circle(
            id: code,
            name: trimmedName,
            ownerId: uid,
            memberIds: <String>[uid],
            createdAt: DateTime.now(),
          ).toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        batch.set(_members(code).doc(uid), <String, dynamic>{
          ...stats.toMap(),
          'joinedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await batch.commit();

        return code;
      }

      throw const CircleFailure(
        'Could not create a circle. Please try again.',
      );
    } on FirebaseException catch (error) {
      throw CircleFailure(HabitService.messageForCode(error.code));
    }
  }

  /// Joins an existing circle by its code.
  Future<void> joinCircle({
    required String uid,
    required String code,
    required MemberStats stats,
  }) async {
    final String normalized = CircleCode.normalize(code);
    final String? validation = CircleCode.validate(normalized);
    if (validation != null) {
      throw CircleFailure(validation);
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _circles
          .doc(normalized)
          .get();
      if (!doc.exists) {
        throw const CircleFailure('No circle found with that code.');
      }

      final Circle circle = Circle.fromMap(normalized, doc.data()!);
      if (circle.isMember(uid)) {
        throw const CircleFailure('You are already in this circle.');
      }
      if (circle.isBanned(uid)) {
        throw const CircleFailure("You can't join this circle.");
      }
      if (circle.memberIds.length >= Circle.maxMembers) {
        throw const CircleFailure('This circle is full.');
      }

      // The member create rule reads the circle with getAfter(), so both writes
      // must commit together.
      final WriteBatch batch = _firestore.batch();
      batch.update(_circles.doc(normalized), <String, dynamic>{
        'memberIds': FieldValue.arrayUnion(<String>[uid]),
      });
      batch.set(_members(normalized).doc(uid), <String, dynamic>{
        ...stats.toMap(),
        'joinedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw const CircleFailure(
          'Could not join this circle. It may be full.',
        );
      }
      throw CircleFailure(HabitService.messageForCode(error.code));
    }
  }

  /// Removes the user from a circle.
  Future<void> leaveCircle({
    required String uid,
    required Circle circle,
  }) async {
    if (circle.isOwner(uid)) {
      throw const CircleFailure(
        'The owner cannot leave. Delete the circle instead.',
      );
    }

    try {
      final WriteBatch batch = _firestore.batch();
      batch.update(_circles.doc(circle.id), <String, dynamic>{
        'memberIds': FieldValue.arrayRemove(<String>[uid]),
      });
      batch.delete(_members(circle.id).doc(uid));
      await batch.commit();
    } on FirebaseException catch (error) {
      throw CircleFailure(HabitService.messageForCode(error.code));
    }
  }

  /// Owner-only: removes another member and blocks them from rejoining.
  Future<void> removeMember({
    required String ownerUid,
    required Circle circle,
    required String memberUid,
  }) async {
    if (!circle.isOwner(ownerUid)) {
      throw const CircleFailure('Only the owner can remove members.');
    }
    if (memberUid == ownerUid) {
      throw const CircleFailure('The owner cannot be removed.');
    }
    if (!circle.memberIds.contains(memberUid)) {
      throw const CircleFailure('That person is no longer in the circle.');
    }

    try {
      // One batch: leaving the member list, being added to bannedIds and
      // deleting their leaderboard row must all happen together. Without the
      // ban they could simply rejoin with the same code.
      final WriteBatch batch = _firestore.batch();
      batch.update(_circles.doc(circle.id), <String, dynamic>{
        'memberIds': FieldValue.arrayRemove(<String>[memberUid]),
        'bannedIds': FieldValue.arrayUnion(<String>[memberUid]),
      });
      batch.delete(_members(circle.id).doc(memberUid));
      await batch.commit();
    } on FirebaseException catch (error) {
      throw CircleFailure(HabitService.messageForCode(error.code));
    }
  }

  /// Deletes a circle and every member document. Owner only.
  Future<void> deleteCircle({
    required String uid,
    required Circle circle,
  }) async {
    if (!circle.isOwner(uid)) {
      throw const CircleFailure('Only the owner can delete this circle.');
    }

    try {
      // Messages first: the message delete rule still needs the circle
      // document to exist.
      await _deleteAllMessages(circle.id);

      final QuerySnapshot<Map<String, dynamic>> members = await _members(
        circle.id,
      ).get();

      final WriteBatch batch = _firestore.batch();
      for (final doc in members.docs) {
        batch.delete(doc.reference);
      }
      // A circle has at most 20 members, well under the 500-write batch limit.
      batch.delete(_circles.doc(circle.id));
      await batch.commit();
    } on FirebaseException catch (error) {
      throw CircleFailure(HabitService.messageForCode(error.code));
    }
  }

  /// Firestore never deletes subcollections automatically, so the chat is
  /// removed by hand in batches of 400. Source.server fails fast when offline
  /// instead of looping over cached documents.
  Future<void> _deleteAllMessages(String circleId) async {
    final Query<Map<String, dynamic>> messages = _circles
        .doc(circleId)
        .collection('messages');

    for (int round = 0; round < 50; round++) {
      final QuerySnapshot<Map<String, dynamic>> snapshot = await messages
          .limit(400)
          .get(const GetOptions(source: Source.server));

      if (snapshot.docs.isEmpty) {
        return;
      }

      final WriteBatch batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snapshot.docs.length < 400) {
        return;
      }
    }
  }

  /// Publishes the user's stats to every circle they belong to.
  Future<void> updateMyStats({
    required String uid,
    required List<String> circleIds,
    required MemberStats stats,
  }) async {
    bool failed = false;

    for (final String circleId in circleIds) {
      try {
        // update() not set(): joinedAt must stay unchanged, as the rule
        // requires. Each circle is written on its own so one failure does not
        // block the rest.
        await _members(circleId).doc(uid).update(<String, dynamic>{
          ...stats.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        failed = true;
      }
    }

    if (failed) {
      throw const CircleFailure('Something went wrong. Please try again.');
    }
  }
}
