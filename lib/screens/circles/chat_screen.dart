import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/chat_message.dart';
import '../../models/circle.dart';
import '../../providers/chat_provider.dart';
import '../../providers/chat_room_provider.dart';
import '../../providers/circle_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/chat_service.dart';
import '../../utils/chat_date_label.dart';
import '../../utils/chat_grouping.dart';
import '../../widgets/chat_bubble.dart';
import '../../widgets/confirm_action_dialog.dart';
import '../../widgets/connectivity_banner.dart';
import '../../widgets/date_chip.dart';

/// One circle's chat room.
class ChatScreen extends StatelessWidget {
  const ChatScreen({
    super.key,
    required this.circleId,
    required this.circleName,
  });

  final String circleId;
  final String circleName;

  @override
  Widget build(BuildContext context) {
    final User? user = context.watch<User?>();
    if (user == null) {
      return const SizedBox.shrink();
    }

    return ChangeNotifierProvider<ChatRoomProvider>(
      create: (ctx) => ChatRoomProvider(
        ctx.read<ChatService>(),
        circleId: circleId,
        uid: user.uid,
        onSeen: (time) => ctx.read<ChatProvider>().markSeen(circleId, time),
      )..start(),
      child: _ChatView(
        circleId: circleId,
        circleName: circleName,
        user: user,
      ),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({
    required this.circleId,
    required this.circleName,
    required this.user,
  });

  final String circleId;
  final String circleName;
  final User user;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _closing = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Circle? _findCircle(CircleProvider provider) {
    for (final Circle circle in provider.circles) {
      if (circle.id == widget.circleId) {
        return circle;
      }
    }
    return null;
  }

  Future<void> _send() async {
    final ChatRoomProvider room = context.read<ChatRoomProvider>();
    final ProfileProvider profile = context.read<ProfileProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final String text = _controller.text;
    if (ChatMessage.validateText(text) != null) {
      return;
    }

    // Clear at once so a double tap cannot send twice.
    _controller.clear();
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }

    final bool ok = await room.send(
      text,
      profile.displayName(widget.user),
    );
    if (!mounted) {
      return;
    }
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            room.actionError ?? 'Something went wrong. Please try again.',
          ),
        ),
      );
      // Restore the text so the user does not lose it.
      if (_controller.text.isEmpty) {
        _controller.text = text;
      }
      room.clearActionError();
    }
  }

  Future<void> _showActions(ChatItemInfo info, Circle? circle) async {
    final ChatRoomProvider room = context.read<ChatRoomProvider>();
    final ChatMessage message = info.message;

    final bool canDelete =
        !message.isPending &&
        (info.isMine || (circle != null && circle.isOwner(widget.user.uid)));

    final String? action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final Color errorColor = Theme.of(context).colorScheme.error;

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy message'),
                onTap: () => Navigator.of(sheetContext).pop('copy'),
              ),
              if (canDelete)
                ListTile(
                  leading: Icon(Icons.delete_outline_rounded,
                      color: errorColor),
                  title: Text(
                    'Delete message',
                    style: TextStyle(color: errorColor),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop('delete'),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || action == null) {
      return;
    }

    if (action == 'copy') {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      await Clipboard.setData(ClipboardData(text: message.text));
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Message copied')),
      );
      return;
    }

    if (action == 'delete') {
      final bool confirmed = await confirmAction(
        context,
        title: 'Delete message?',
        message: 'This removes it for everyone in the circle.',
        confirmLabel: 'Delete',
      );
      if (!confirmed || !mounted) {
        return;
      }

      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      final bool ok = await room.deleteMessage(message.id);
      if (!mounted) {
        return;
      }
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              room.actionError ?? 'Something went wrong. Please try again.',
            ),
          ),
        );
        room.clearActionError();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final CircleProvider circleProvider = context.watch<CircleProvider>();
    final ChatRoomProvider room = context.watch<ChatRoomProvider>();
    final Circle? circle = _findCircle(circleProvider);

    // Removed by the owner or the circle was deleted while the chat is open.
    if (circle == null && !circleProvider.isLoading && !_closing) {
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          const SnackBar(content: Text('You no longer have access to this chat')),
        );
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.circleName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${circle?.memberCount ?? 0} members',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Pushed outside the shell, so the chat needs its own banner.
          const ConnectivityBanner(),
          Expanded(child: _messageArea(room, circle)),
          _inputBar(),
        ],
      ),
    );
  }

  Widget _messageArea(ChatRoomProvider room, Circle? circle) {
    if (room.isLoading && room.messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(12),
        children: List<Widget>.generate(
          4,
          (index) => _placeholderBubble(index.isEven),
        ),
      );
    }

    if (room.errorMessage != null && room.messages.isEmpty) {
      final TextTheme textTheme = Theme.of(context).textTheme;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              room.errorMessage!,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: room.retry,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (room.messages.isEmpty) {
      final TextTheme textTheme = Theme.of(context).textTheme;
      final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 48,
              color: subtitleColor,
            ),
            const SizedBox(height: 12),
            Text('No messages yet', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Say hi to your circle.',
              style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
            ),
          ],
        ),
      );
    }

    final List<ChatItemInfo> items = ChatGrouping.build(
      room.messages,
      widget.user.uid,
    );
    final DateTime now = DateTime.now();

    return ListView.builder(
      reverse: true,
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final ChatItemInfo info = items[index];

        return Column(
          key: ValueKey<String>(info.message.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChatBubble(
              info: info,
              onLongPress: () => _showActions(info, circle),
            ),
            // In a reversed list the chip goes after the bubble in the
            // children so it appears above it on screen.
            if (info.showDateHeader)
              DateChip(
                ChatDateLabel.label(info.message.createdAt, now),
              ),
          ],
        );
      },
    );
  }

  Widget _placeholderBubble(bool mine) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 200,
        height: 44,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  Widget _inputBar() {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, child) {
                if (value.text.length <= 450) {
                  return const SizedBox.shrink();
                }
                return Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${value.text.length}/${ChatMessage.maxLength}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              },
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: <TextInputFormatter>[
                      LengthLimitingTextInputFormatter(ChatMessage.maxLength),
                    ],
                    decoration: InputDecoration(
                      hintText: 'Message',
                      counterText: '',
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide(color: colors.primary),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, child) {
                    return IconButton.filled(
                      icon: const Icon(Icons.send_rounded),
                      onPressed: value.text.trim().isEmpty ? null : _send,
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
