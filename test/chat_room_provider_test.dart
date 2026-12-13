import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/chat_message.dart';
import 'package:habitflow/providers/chat_room_provider.dart';
import 'package:habitflow/services/chat_service.dart';

class FakeChatService implements ChatService {
  final StreamController<ChatSnapshot> controller =
      StreamController<ChatSnapshot>.broadcast();

  final List<({String circleId, String uid, String senderName, String text})>
      sends = <({String circleId, String uid, String senderName, String text})>[];
  final List<String> deletes = <String>[];

  bool shouldFail = false;
  Completer<void>? sendGate;
  Completer<void>? deleteGate;

  @override
  Stream<ChatSnapshot> messagesStream(String circleId) => controller.stream;

  @override
  Future<void> sendMessage({
    required String circleId,
    required String uid,
    required String senderName,
    required String text,
  }) async {
    sends.add(
      (circleId: circleId, uid: uid, senderName: senderName, text: text),
    );
    if (sendGate != null) {
      await sendGate!.future;
    }
    if (shouldFail) {
      throw const ChatFailure('fail');
    }
  }

  @override
  Future<void> deleteMessage(String circleId, String messageId) async {
    deletes.add(messageId);
    if (deleteGate != null) {
      await deleteGate!.future;
    }
    if (shouldFail) {
      throw const ChatFailure('fail');
    }
  }

  @override
  Stream<ChatMessage?> latestMessageStream(String circleId) =>
      throw UnimplementedError();
}

void main() {
  late FakeChatService fake;
  late ChatRoomProvider provider;
  DateTime? seenAt;
  bool disposed = false;

  ChatMessage message(
    String id,
    String sender,
    DateTime at, {
    bool pending = false,
  }) {
    return ChatMessage(
      id: id,
      senderId: sender,
      senderName: sender,
      text: 'Text $id',
      createdAt: at,
      isPending: pending,
    );
  }

  void disposeProvider() {
    if (!disposed) {
      disposed = true;
      provider.dispose();
    }
  }

  setUp(() {
    fake = FakeChatService();
    seenAt = null;
    disposed = false;
    provider = ChatRoomProvider(
      fake,
      circleId: 'C1',
      uid: 'u1',
      onSeen: (time) => seenAt = time,
    );
  });

  tearDown(() async {
    disposeProvider();
    await fake.controller.close();
  });

  test('starts loading', () {
    provider.start();

    expect(provider.isLoading, isTrue);
  });

  test('data sets the messages and stops loading', () async {
    provider.start();
    final DateTime at = DateTime(2026, 12, 12, 10);
    fake.controller.add(ChatSnapshot(<ChatMessage>[message('m1', 'sam', at)], false));
    await Future<void>.delayed(Duration.zero);

    expect(provider.messages.length, 1);
    expect(provider.isLoading, isFalse);
  });

  test('a cached empty page keeps loading until the server answers', () async {
    provider.start();

    fake.controller.add(const ChatSnapshot(<ChatMessage>[], true));
    await Future<void>.delayed(Duration.zero);
    expect(provider.isLoading, isTrue);

    fake.controller.add(
      ChatSnapshot(<ChatMessage>[message('m1', 'sam', DateTime(2026, 12, 12))], false),
    );
    await Future<void>.delayed(Duration.zero);
    expect(provider.isLoading, isFalse);
  });

  test('onSeen uses the newest confirmed message', () async {
    final DateTime newest = DateTime(2026, 12, 12, 11);
    final DateTime confirmed = DateTime(2026, 12, 12, 10);
    provider.start();

    fake.controller.add(
      ChatSnapshot(<ChatMessage>[
        message('m2', 'sam', newest, pending: true),
        message('m1', 'sam', confirmed),
      ], false),
    );
    await Future<void>.delayed(Duration.zero);

    expect(seenAt, confirmed);
  });

  test('onSeen is not called when every message is pending', () async {
    provider.start();
    fake.controller.add(
      ChatSnapshot(<ChatMessage>[
        message('m1', 'sam', DateTime(2026, 12, 12), pending: true),
      ], false),
    );
    await Future<void>.delayed(Duration.zero);

    expect(seenAt, isNull);
  });

  test('a stream error sets errorMessage', () async {
    provider.start();
    fake.controller.addError(StateError('boom'));
    await Future<void>.delayed(Duration.zero);

    expect(
      provider.errorMessage,
      "Couldn't load the chat. Check your connection and try again.",
    );
    expect(provider.isLoading, isFalse);
  });

  test('blank text is refused without calling the service', () async {
    final bool ok = await provider.send('   ', 'Sara');

    expect(ok, isFalse);
    expect(provider.actionError, 'Type a message first');
    expect(fake.sends, isEmpty);
  });

  test('a successful send cleans the text and sanitises the name', () async {
    final bool ok = await provider.send('  hello  ', '  Sara  ');

    expect(ok, isTrue);
    expect(fake.sends.single.text, 'hello');
    expect(fake.sends.single.senderName, 'Sara');
    expect(fake.sends.single.uid, 'u1');
    expect(fake.sends.single.circleId, 'C1');
  });

  test('a failed send returns false and sets actionError', () async {
    fake.shouldFail = true;

    final bool ok = await provider.send('hello', 'Sara');

    expect(ok, isFalse);
    expect(provider.actionError, 'fail');
  });

  test('send does not block the stream', () async {
    fake.sendGate = Completer<void>();
    provider.start();

    final Future<bool> pending = provider.send('hello', 'Sara');
    await Future<void>.delayed(Duration.zero);
    expect(fake.sends.length, 1);

    fake.controller.add(
      ChatSnapshot(<ChatMessage>[message('m1', 'u1', DateTime(2026, 12, 12))], false),
    );
    await Future<void>.delayed(Duration.zero);
    expect(provider.messages.length, 1);

    fake.sendGate!.complete();
    expect(await pending, isTrue);
  });

  test('deleteMessage success and failure', () async {
    expect(await provider.deleteMessage('m1'), isTrue);
    expect(fake.deletes, <String>['m1']);

    fake.shouldFail = true;
    expect(await provider.deleteMessage('m2'), isFalse);
    expect(provider.actionError, 'fail');
  });

  test('retry restarts loading', () async {
    provider.start();
    fake.controller.add(
      ChatSnapshot(<ChatMessage>[message('m1', 'sam', DateTime(2026, 12, 12))], false),
    );
    await Future<void>.delayed(Duration.zero);
    expect(provider.isLoading, isFalse);

    provider.retry();
    expect(provider.isLoading, isTrue);
  });

  test('a blocked send completing after dispose does not throw', () async {
    fake.sendGate = Completer<void>();
    final Future<bool> pending = provider.send('hello', 'Sara');
    await Future<void>.delayed(Duration.zero);

    disposeProvider();
    fake.sendGate!.complete();

    expect(await pending, isTrue);
  });
}
