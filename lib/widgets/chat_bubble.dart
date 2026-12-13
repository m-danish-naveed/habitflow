import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../utils/chat_date_label.dart';
import '../utils/chat_grouping.dart';

/// One chat message bubble.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.info, this.onLongPress});

  final ChatItemInfo info;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final ChatMessage message = info.message;

    final Color bubbleColor = info.isMine
        ? colors.primary
        : colors.surfaceContainerHighest;
    final Color textColor = info.isMine ? colors.onPrimary : colors.onSurface;

    // The corner nearest the sender is squared off.
    final BorderRadius radius = BorderRadius.only(
      topLeft: Radius.circular(info.isMine ? 18 : 4),
      topRight: Radius.circular(info.isMine ? 4 : 18),
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );

    final Widget bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.78,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bubbleColor, borderRadius: radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (info.showSenderName) ...[
            Text(
              message.senderName,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
          ],
          Text(
            message.text,
            style: theme.textTheme.bodyLarge?.copyWith(color: textColor),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ChatDateLabel.time(message.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: textColor.withValues(alpha: 0.7),
                ),
              ),
              if (message.isPending) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.schedule_rounded,
                  size: 12,
                  color: textColor.withValues(alpha: 0.7),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: info.isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          GestureDetector(onLongPress: onLongPress, child: bubble),
        ],
      ),
    );
  }
}
