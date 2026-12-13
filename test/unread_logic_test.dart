import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/chat_message.dart';
import 'package:habitflow/utils/unread_logic.dart';

void main() {
  ChatMessage message(String sender, DateTime at) => ChatMessage(
    id: 'm1',
    senderId: sender,
    senderName: 'Sender',
    text: 'Hi',
    createdAt: at,
  );

  final DateTime seen = DateTime(2026, 12, 12, 10);

  test('no latest message means no unread', () {
    expect(
      UnreadLogic.isUnread(latest: null, lastSeen: seen, myUid: 'me'),
      isFalse,
    );
  });

  test('no signed-in user means no unread', () {
    expect(
      UnreadLogic.isUnread(
        latest: message('sam', DateTime(2026, 12, 12, 11)),
        lastSeen: seen,
        myUid: null,
      ),
      isFalse,
    );
  });

  test('your own message is never unread', () {
    expect(
      UnreadLogic.isUnread(
        latest: message('me', DateTime(2026, 12, 12, 11)),
        lastSeen: null,
        myUid: 'me',
      ),
      isFalse,
    );
  });

  test('a message with no lastSeen marker is unread', () {
    expect(
      UnreadLogic.isUnread(
        latest: message('sam', DateTime(2026, 12, 12, 9)),
        lastSeen: null,
        myUid: 'me',
      ),
      isTrue,
    );
  });

  test('newer than lastSeen is unread', () {
    expect(
      UnreadLogic.isUnread(
        latest: message('sam', DateTime(2026, 12, 12, 11)),
        lastSeen: seen,
        myUid: 'me',
      ),
      isTrue,
    );
  });

  test('equal to lastSeen is read', () {
    expect(
      UnreadLogic.isUnread(
        latest: message('sam', seen),
        lastSeen: seen,
        myUid: 'me',
      ),
      isFalse,
    );
  });

  test('older than lastSeen is read', () {
    expect(
      UnreadLogic.isUnread(
        latest: message('sam', DateTime(2026, 12, 12, 9)),
        lastSeen: seen,
        myUid: 'me',
      ),
      isFalse,
    );
  });
}
