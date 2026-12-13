import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/chat_message.dart';
import 'package:habitflow/utils/chat_grouping.dart';

void main() {
  const String me = 'me';

  ChatMessage msg(String id, String sender, DateTime at) {
    return ChatMessage(
      id: id,
      senderId: sender,
      senderName: sender,
      text: id,
      createdAt: at,
    );
  }

  final DateTime morning = DateTime(2026, 12, 12, 9);
  final DateTime noon = DateTime(2026, 12, 12, 12);
  final DateTime evening = DateTime(2026, 12, 12, 20);
  final DateTime nextDay = DateTime(2026, 12, 13, 9);

  group('ChatGrouping basics', () {
    test('an empty list gives an empty result', () {
      expect(ChatGrouping.build(<ChatMessage>[], me), isEmpty);
    });

    test('a single message from another user shows both headers', () {
      final List<ChatItemInfo> items = ChatGrouping.build(
        <ChatMessage>[msg('m1', 'sam', noon)],
        me,
      );

      expect(items.single.showDateHeader, isTrue);
      expect(items.single.showSenderName, isTrue);
      expect(items.single.isMine, isFalse);
    });
  });

  group('ChatGrouping runs', () {
    test('a run from the same sender only names the oldest', () {
      final List<ChatItemInfo> items = ChatGrouping.build(
        <ChatMessage>[
          msg('m2', 'sam', noon), // newer
          msg('m1', 'sam', morning), // older
        ],
        me,
      );

      expect(items[1].showDateHeader, isTrue);
      expect(items[1].showSenderName, isTrue);
      expect(items[0].showDateHeader, isFalse);
      expect(items[0].showSenderName, isFalse);
    });

    test('different senders both show their names', () {
      final List<ChatItemInfo> items = ChatGrouping.build(
        <ChatMessage>[
          msg('m2', 'kim', noon),
          msg('m1', 'sam', morning),
        ],
        me,
      );

      expect(items[0].showSenderName, isTrue);
      expect(items[1].showSenderName, isTrue);
      expect(items[0].showDateHeader, isFalse);
      expect(items[1].showDateHeader, isTrue);
    });

    test('three messages A, A, B name the oldest A and B', () {
      final List<ChatItemInfo> items = ChatGrouping.build(
        <ChatMessage>[
          msg('b', 'kim', evening),
          msg('a2', 'sam', noon),
          msg('a1', 'sam', morning),
        ],
        me,
      );

      expect(items[2].showSenderName, isTrue); // a1
      expect(items[1].showSenderName, isFalse); // a2
      expect(items[0].showSenderName, isTrue); // b
    });
  });

  group('ChatGrouping my messages and days', () {
    test('my messages never show a name but can show a date header', () {
      final List<ChatItemInfo> items = ChatGrouping.build(
        <ChatMessage>[msg('m1', me, noon)],
        me,
      );

      expect(items.single.isMine, isTrue);
      expect(items.single.showSenderName, isFalse);
      expect(items.single.showDateHeader, isTrue);
    });

    test('a new day shows the header and the name again', () {
      final List<ChatItemInfo> items = ChatGrouping.build(
        <ChatMessage>[
          msg('m2', 'sam', nextDay),
          msg('m1', 'sam', evening),
        ],
        me,
      );

      expect(items[0].showDateHeader, isTrue);
      expect(items[0].showSenderName, isTrue);
      expect(items[1].showDateHeader, isTrue);
    });
  });

  test('the input list is not mutated', () {
    final List<ChatMessage> input = <ChatMessage>[
      msg('m2', 'sam', noon),
      msg('m1', 'sam', morning),
    ];

    ChatGrouping.build(input, me);

    expect(input.first.id, 'm2');
    expect(input.last.id, 'm1');
  });
}
