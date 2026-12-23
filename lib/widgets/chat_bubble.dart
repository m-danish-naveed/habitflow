import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../theme/app_tokens.dart';
import '../utils/chat_date_label.dart';
import '../utils/chat_grouping.dart';

/// One chat message bubble: radius 18, mine in terracotta, others muted.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.info, this.onLongPress});

  final ChatItemInfo info;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ChatMessage message = info.message;

    final Color bubbleColor = info.isMine
        ? tokens.primary
        : tokens.surfaceMuted;
    final Color textColor = info.isMine ? tokens.onPrimary : tokens.ink;
    final Color timeColor = textColor.withValues(alpha: 0.72);
    final Color senderColor = info.isMine ? tokens.onPrimary : tokens.primary;

    final Widget bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.78,
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (info.showSenderName) ...[
            Text(
              message.senderName,
              style: textTheme.labelSmall?.copyWith(color: senderColor),
            ),
            const SizedBox(height: 2),
          ],
          Text(
            message.text,
            style: textTheme.bodyLarge?.copyWith(color: textColor),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ChatDateLabel.time(message.createdAt),
                style: textTheme.labelSmall?.copyWith(
                  color: timeColor,
                  fontWeight: FontWeight.w400,
                ),
              ),
              if (message.isPending) ...[
                const SizedBox(width: 4),
                Icon(Icons.schedule_rounded, size: 12, color: timeColor),
              ],
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: info.isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [GestureDetector(onLongPress: onLongPress, child: bubble)],
      ),
    );
  }
}
