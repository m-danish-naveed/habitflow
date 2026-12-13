import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/chat_message.dart';

void main() {
  final DateTime createdAt = DateTime(2026, 12, 12, 18, 30);

  ChatMessage buildMessage() => ChatMessage(
    id: 'm1',
    senderId: 'u1',
    senderName: 'Danish',
    text: 'Hello circle',
    createdAt: createdAt,
  );

  group('ChatMessage.toMap', () {
    test('contains exactly senderId, senderName and text', () {
      final Map<String, dynamic> map = buildMessage().toMap();

      expect(map.keys.toSet(), <String>{'senderId', 'senderName', 'text'});
      expect(map['senderId'], 'u1');
      expect(map['senderName'], 'Danish');
      expect(map['text'], 'Hello circle');
    });
  });

  group('ChatMessage.fromMap', () {
    test('restores the stored values', () {
      final ChatMessage message = ChatMessage.fromMap('m1', <String, dynamic>{
        'senderId': 'u1',
        'senderName': 'Danish',
        'text': 'Hello circle',
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(message.id, 'm1');
      expect(message.senderId, 'u1');
      expect(message.senderName, 'Danish');
      expect(message.text, 'Hello circle');
      expect(message.createdAt, createdAt);
    });

    test('an empty map does not crash and uses defaults', () {
      final ChatMessage message = ChatMessage.fromMap(
        'm2',
        <String, dynamic>{},
      );

      expect(message.senderId, '');
      expect(message.senderName, 'Member');
      expect(message.text, '');
      expect(message.createdAt, isA<DateTime>());
    });

    test('null createdAt does not crash', () {
      final ChatMessage message = ChatMessage.fromMap('m3', <String, dynamic>{
        'createdAt': null,
      });

      expect(message.createdAt, isA<DateTime>());
    });

    test('isPending defaults to false and can be set', () {
      expect(
        ChatMessage.fromMap('m4', <String, dynamic>{}).isPending,
        isFalse,
      );
      expect(
        ChatMessage.fromMap('m5', <String, dynamic>{}, isPending: true).isPending,
        isTrue,
      );
    });
  });

  group('ChatMessage.validateText', () {
    test('blank text is rejected', () {
      expect(ChatMessage.validateText(null), 'Type a message first');
      expect(ChatMessage.validateText(''), 'Type a message first');
      expect(ChatMessage.validateText('   '), 'Type a message first');
    });

    test('normal text passes', () {
      expect(ChatMessage.validateText('hi'), isNull);
      expect(ChatMessage.validateText('  hi  '), isNull);
    });

    test('500 characters passes and 501 fails', () {
      expect(ChatMessage.validateText('a' * 500), isNull);
      expect(
        ChatMessage.validateText('a' * 501),
        'Message must be 500 characters or fewer',
      );
    });
  });

  test('clean trims the text', () {
    expect(ChatMessage.clean('  hello  '), 'hello');
  });
}
