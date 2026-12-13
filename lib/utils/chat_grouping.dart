import '../models/chat_message.dart';

/// What one chat row needs to know about its neighbours.
class ChatItemInfo {
  const ChatItemInfo({
    required this.message,
    required this.isMine,
    required this.showDateHeader,
    required this.showSenderName,
  });

  final ChatMessage message;
  final bool isMine;
  final bool showDateHeader;
  final bool showSenderName;
}

/// Decides which rows show a date header and a sender name.
class ChatGrouping {
  const ChatGrouping._();

  /// Compares the calendar parts of the two values as they are.
  static bool sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// [newestFirst] is the order the chat is displayed in (a reversed list).
  static List<ChatItemInfo> build(
    List<ChatMessage> newestFirst,
    String myUid,
  ) {
    final List<ChatItemInfo> items = <ChatItemInfo>[];

    for (int i = 0; i < newestFirst.length; i++) {
      final ChatMessage message = newestFirst[i];

      // Newest first, so the older neighbour is at index i + 1. The first
      // message of a day or of a run is the oldest one, and in a reversed list
      // that is the row drawn first from the top.
      final ChatMessage? older = i + 1 < newestFirst.length
          ? newestFirst[i + 1]
          : null;

      final bool isMine = message.senderId == myUid;
      final bool showDateHeader =
          older == null || !sameDay(older.createdAt, message.createdAt);
      final bool showSenderName =
          !isMine &&
          (older == null ||
              older.senderId != message.senderId ||
              showDateHeader);

      items.add(
        ChatItemInfo(
          message: message,
          isMine: isMine,
          showDateHeader: showDateHeader,
          showSenderName: showSenderName,
        ),
      );
    }

    return items;
  }
}
