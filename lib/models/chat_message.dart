import 'package:cloud_firestore/cloud_firestore.dart';

/// One message in a circle's chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.isPending = false,
  });

  static const int maxLength = 500;

  /// The document ID.
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;

  /// True while an optimistic, not-yet-saved message is shown.
  final bool isPending;

  /// The fields a sender controls.
  /// id is the document ID, createdAt comes from the service as a server
  /// timestamp (the rule requires request.time), and isPending only describes
  /// the local optimistic state.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
    };
  }

  factory ChatMessage.fromMap(
    String id,
    Map<String, dynamic> map, {
    bool isPending = false,
  }) {
    final dynamic rawCreatedAt = map['createdAt'];

    return ChatMessage(
      id: id,
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? 'Member',
      text: map['text'] as String? ?? '',
      // A server timestamp is null for a moment after the write.
      createdAt: rawCreatedAt is Timestamp
          ? rawCreatedAt.toDate()
          : DateTime.now(),
      isPending: isPending,
    );
  }

  /// Dart counts UTF-16 units, which is never fewer than the characters the
  /// security rule counts, so any text that passes here also passes the rule.
  static String? validateText(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Type a message first';
    }
    if (text.length > maxLength) {
      return 'Message must be 500 characters or fewer';
    }
    return null;
  }

  static String clean(String value) => value.trim();
}
