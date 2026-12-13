import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/models/chat_message.dart';
import 'package:habitflow/utils/chat_grouping.dart';
import 'package:habitflow/widgets/chat_bubble.dart';

void main() {
  ChatMessage message({bool pending = false}) => ChatMessage(
    id: 'm1',
    senderId: 'u1',
    senderName: 'Sara',
    text: 'Hello circle',
    createdAt: DateTime(2026, 12, 12, 9, 5),
    isPending: pending,
  );

  ChatItemInfo info({
    bool isMine = false,
    bool showSenderName = false,
    bool showDateHeader = false,
    bool pending = false,
  }) {
    return ChatItemInfo(
      message: message(pending: pending),
      isMine: isMine,
      showDateHeader: showDateHeader,
      showSenderName: showSenderName,
    );
  }

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: child),
    );
  }

  testWidgets('shows the message text', (tester) async {
    await tester.pumpWidget(wrap(ChatBubble(info: info())));

    expect(find.text('Hello circle'), findsOneWidget);
  });

  testWidgets('the sender name only shows when flagged', (tester) async {
    await tester.pumpWidget(wrap(ChatBubble(info: info())));
    expect(find.text('Sara'), findsNothing);

    await tester.pumpWidget(
      wrap(ChatBubble(info: info(showSenderName: true))),
    );
    expect(find.text('Sara'), findsOneWidget);
  });

  testWidgets('a pending message shows the clock', (tester) async {
    await tester.pumpWidget(wrap(ChatBubble(info: info(pending: true))));
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);

    await tester.pumpWidget(wrap(ChatBubble(info: info(pending: false))));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.schedule_rounded), findsNothing);
  });

  testWidgets('a long press calls onLongPress', (tester) async {
    int presses = 0;

    await tester.pumpWidget(
      wrap(ChatBubble(info: info(), onLongPress: () => presses += 1)),
    );

    await tester.longPress(find.text('Hello circle'));

    expect(presses, 1);
  });

  testWidgets('my bubble is right aligned and others are left', (tester) async {
    Row rowOf(WidgetTester tester) {
      return tester.widget<Row>(
        find
            .descendant(
              of: find.byType(ChatBubble),
              matching: find.byType(Row),
            )
            .first,
      );
    }

    await tester.pumpWidget(wrap(ChatBubble(info: info(isMine: true))));
    expect(rowOf(tester).mainAxisAlignment, MainAxisAlignment.end);

    await tester.pumpWidget(wrap(ChatBubble(info: info(isMine: false))));
    await tester.pumpAndSettle();
    expect(rowOf(tester).mainAxisAlignment, MainAxisAlignment.start);
  });
}
