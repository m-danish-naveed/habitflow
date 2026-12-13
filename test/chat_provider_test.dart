import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/chat_message.dart';
import 'package:habitflow/providers/chat_provider.dart';
import 'package:habitflow/services/chat_read_service.dart';
import 'package:habitflow/services/chat_service.dart';

class FakeChatService implements ChatService {
  final Map<String, StreamController<ChatMessage?>> latestControllers =
      <String, StreamController<ChatMessage?>>{};

  StreamController<ChatMessage?> controllerFor(String circleId) {
    return latestControllers.putIfAbsent(
      circleId,
      () => StreamController<ChatMessage?>.broadcast(),
    );
  }

  @override
  Stream<ChatMessage?> latestMessageStream(String circleId) {
    return controllerFor(circleId).stream;
  }

  @override
  Stream<ChatSnapshot> messagesStream(String circleId) =>
      throw UnimplementedError();

  @override
  Future<void> sendMessage({
    required String circleId,
    required String uid,
    required String senderName,
    required String text,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteMessage(String circleId, String messageId) =>
      throw UnimplementedError();
}

class FakeChatReadService implements ChatReadService {
  final Map<String, DateTime> store = <String, DateTime>{};
  Completer<void>? gate;
  int markCalls = 0;

  @override
  Future<DateTime?> lastSeen(String uid, String circleId) async {
    if (gate != null) {
      await gate!.future;
    }
    return store['$uid|$circleId'];
  }

  @override
  Future<void> markSeen(String uid, String circleId, DateTime time) async {
    markCalls++;
    store['$uid|$circleId'] = time;
  }
}

void main() {
  late FakeChatService fake;
  late FakeChatReadService reads;
  late ChatProvider provider;
  bool disposed = false;

  void disposeProvider() {
    if (!disposed) {
      disposed = true;
      provider.dispose();
    }
  }

  ChatMessage message(String sender, DateTime at) => ChatMessage(
    id: 'm1',
    senderId: sender,
    senderName: 'Sender',
    text: 'Hi',
    createdAt: at,
  );

  setUp(() {
    fake = FakeChatService();
    reads = FakeChatReadService();
    disposed = false;
    provider = ChatProvider(fake, reads);
  });

  tearDown(() async {
    disposeProvider();
    for (final controller in fake.latestControllers.values) {
      await controller.close();
    }
  });

  group('ChatProvider.updateCircles', () {
    test('ready false subscribes to nothing', () async {
      provider.updateCircles('u1', <String>['c1'], ready: false);
      await Future<void>.delayed(Duration.zero);

      expect(fake.latestControllers, isEmpty);
    });

    test('subscribes to every circle', () async {
      provider.updateCircles('u1', <String>['c1', 'c2'], ready: true);
      await Future<void>.delayed(Duration.zero);

      expect(fake.controllerFor('c1').hasListener, isTrue);
      expect(fake.controllerFor('c2').hasListener, isTrue);
    });

    test('a newer message from another user is unread', () async {
      reads.store['u1|c1'] = DateTime(2026, 12, 12, 10);
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      fake.controllerFor('c1').add(
        message('sam', DateTime(2026, 12, 12, 11)),
      );
      await Future<void>.delayed(Duration.zero);

      expect(provider.hasUnread('c1'), isTrue);
      expect(provider.anyUnread, isTrue);
    });

    test('your own message is not unread', () async {
      reads.store['u1|c1'] = DateTime(2026, 12, 12, 10);
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      fake.controllerFor('c1').add(
        message('u1', DateTime(2026, 12, 12, 11)),
      );
      await Future<void>.delayed(Duration.zero);

      expect(provider.hasUnread('c1'), isFalse);
    });

    test('hasUnread is false until lastSeen has loaded', () async {
      reads.gate = Completer<void>();
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      fake.controllerFor('c1').add(
        message('sam', DateTime(2026, 12, 12, 11)),
      );
      await Future<void>.delayed(Duration.zero);

      expect(provider.hasUnread('c1'), isFalse);

      reads.gate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(provider.hasUnread('c1'), isTrue);
    });

    test('markSeen clears the unread flag and persists', () async {
      reads.store['u1|c1'] = DateTime(2026, 12, 12, 10);
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      fake.controllerFor('c1').add(
        message('sam', DateTime(2026, 12, 12, 11)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(provider.hasUnread('c1'), isTrue);

      await provider.markSeen('c1', DateTime(2026, 12, 12, 12));

      expect(provider.hasUnread('c1'), isFalse);
      expect(reads.markCalls, 1);
    });

    test('markSeen during loading is not overwritten by older data', () async {
      reads.store['u1|c1'] = DateTime(2026, 12, 12, 10);
      reads.gate = Completer<void>();
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      fake.controllerFor('c1').add(
        message('sam', DateTime(2026, 12, 12, 12)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(provider.hasUnread('c1'), isFalse); // not loaded yet

      await provider.markSeen('c1', DateTime(2026, 12, 12, 13));

      reads.gate!.complete();
      await Future<void>.delayed(Duration.zero);

      expect(provider.hasUnread('c1'), isFalse);
    });

    test('a removed circle cancels its subscription', () async {
      provider.updateCircles('u1', <String>['c1', 'c2'], ready: true);
      await Future<void>.delayed(Duration.zero);

      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      expect(fake.controllerFor('c2').hasListener, isFalse);
    });

    test('a uid change clears everything', () async {
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);
      fake.controllerFor('c1').add(
        message('sam', DateTime(2026, 12, 12, 11)),
      );
      await Future<void>.delayed(Duration.zero);

      provider.updateCircles('u2', <String>[], ready: true);
      await Future<void>.delayed(Duration.zero);

      expect(provider.anyUnread, isFalse);
      expect(fake.controllerFor('c1').hasListener, isFalse);
    });

    test('a null uid with no circles clears everything', () async {
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      provider.updateCircles(null, <String>[], ready: true);

      expect(provider.anyUnread, isFalse);
    });

    test('an event after dispose does not throw', () async {
      provider.updateCircles('u1', <String>['c1'], ready: true);
      await Future<void>.delayed(Duration.zero);

      disposeProvider();
      fake.controllerFor('c1').add(
        message('sam', DateTime(2026, 12, 12, 11)),
      );
      await Future<void>.delayed(Duration.zero);
    });
  });
}
