import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_message.dart';
import 'habit_service.dart';

/// A user-friendly failure for chat operations.
class ChatFailure implements Exception {
  const ChatFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A page of chat messages plus whether it came from the local cache.
class ChatSnapshot {
  const ChatSnapshot(this.messages, this.fromCache);

  final List<ChatMessage> messages;
  final bool fromCache;
}

/// All Firestore work for a circle's chat.
class ChatService {
  ChatService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Only the newest page is loaded to protect the free read quota.
  static const int pageSize = 50;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _messages(String circleId) {
    return _firestore.collection('circles').doc(circleId).collection('messages');
  }

  /// Live chat with metadata changes, so a message can move from "sending" to
  /// "sent". A pending server timestamp sorts as the newest message.
  Stream<ChatSnapshot> messagesStream(String circleId) {
    return _messages(circleId)
        .orderBy('createdAt', descending: true)
        .limit(pageSize)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          final List<ChatMessage> messages = snapshot.docs
              .map(
                (doc) => ChatMessage.fromMap(
                  doc.id,
                  doc.data(),
                  isPending: doc.metadata.hasPendingWrites,
                ),
              )
              .toList();
          return ChatSnapshot(messages, snapshot.metadata.isFromCache);
        });
  }

  /// The newest message only, used for unread dots (one document per circle).
  Stream<ChatMessage?> latestMessageStream(String circleId) {
    return _messages(circleId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) {
            return null;
          }
          final doc = snapshot.docs.first;
          return ChatMessage.fromMap(
            doc.id,
            doc.data(),
            isPending: doc.metadata.hasPendingWrites,
          );
        });
  }

  Future<void> sendMessage({
    required String circleId,
    required String uid,
    required String senderName,
    required String text,
  }) async {
    final String cleaned = ChatMessage.clean(text);
    final String? validation = ChatMessage.validateText(cleaned);
    if (validation != null) {
      throw ChatFailure(validation);
    }

    try {
      await _messages(circleId).add(<String, dynamic>{
        ...ChatMessage(
          id: '',
          senderId: uid,
          senderName: senderName,
          text: cleaned,
          createdAt: DateTime.now(),
        ).toMap(),
        // The rule requires createdAt == request.time.
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw ChatFailure(HabitService.messageForCode(error.code));
    }
  }

  Future<void> deleteMessage(String circleId, String messageId) async {
    try {
      await _messages(circleId).doc(messageId).delete();
    } on FirebaseException catch (error) {
      throw ChatFailure(HabitService.messageForCode(error.code));
    }
  }
}
