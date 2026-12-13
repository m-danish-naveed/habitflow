import 'package:cloud_firestore/cloud_firestore.dart';

/// A circle of friends, stored at circles/{id} where id is the join code.
class Circle {
  const Circle({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.createdAt,
    this.bannedIds = const <String>[],
  });

  static const int maxMembers = 20;
  static const int minNameLength = 2;
  static const int maxNameLength = 30;

  /// The join code, which is also the document ID.
  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final DateTime createdAt;

  /// People the owner removed. They cannot rejoin with the same code.
  final List<String> bannedIds;

  /// The fields written to the document.
  /// id is left out because it is the document ID, and createdAt is left out
  /// because the service writes a server timestamp (the rule requires
  /// createdAt == request.time). bannedIds is left out too: only the owner's
  /// remove action ever writes it, and the create rule allows exactly four
  /// fields.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'ownerId': ownerId,
      'memberIds': memberIds,
    };
  }

  factory Circle.fromMap(String id, Map<String, dynamic> map) {
    final dynamic rawCreatedAt = map['createdAt'];
    final List<dynamic>? rawMembers = map['memberIds'] as List<dynamic>?;
    final List<dynamic>? rawBanned = map['bannedIds'] as List<dynamic>?;

    return Circle(
      id: id,
      name: map['name'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      memberIds: rawMembers?.whereType<String>().toList() ?? <String>[],
      // A server timestamp is null for a moment after the write.
      createdAt: rawCreatedAt is Timestamp
          ? rawCreatedAt.toDate()
          : DateTime.now(),
      bannedIds: rawBanned?.whereType<String>().toList() ?? <String>[],
    );
  }

  bool isMember(String uid) => memberIds.contains(uid);

  bool isBanned(String uid) => bannedIds.contains(uid);

  bool isOwner(String uid) => ownerId == uid;

  int get memberCount => memberIds.length;

  bool get isFull => memberIds.length >= maxMembers;

  /// Same limits as the planned security rule.
  static String? validateName(String? value) {
    final String name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Circle name is required';
    }
    if (name.length < minNameLength) {
      return 'Circle name must be at least 2 characters';
    }
    if (name.length > maxNameLength) {
      return 'Circle name must be 30 characters or fewer';
    }
    return null;
  }
}
