import '../models/chat_message.dart';

/// Decides whether a circle shows an unread dot.
class UnreadLogic {
  const UnreadLogic._();

  /// Both times are server timestamps, so a wrong phone clock cannot break it.
  static bool isUnread({
    required ChatMessage? latest,
    required DateTime? lastSeen,
    required String? myUid,
  }) {
    if (latest == null || myUid == null) {
      return false;
    }
    // Your own messages never count.
    if (latest.senderId == myUid) {
      return false;
    }
    if (lastSeen == null) {
      return true;
    }
    return latest.createdAt.isAfter(lastSeen);
  }
}
