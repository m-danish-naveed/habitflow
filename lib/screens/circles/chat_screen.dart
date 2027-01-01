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
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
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
      child: _ChatView(circleId: circleId, circleName: circleName, user: user),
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
        curve: Curves.easeOutCubic,
      );
    }

    final bool ok = await room.send(text, profile.displayName(widget.user));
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
      builder: (sheetContext) {
        final AppTokens sheetTokens = sheetContext.tokens;
        final TextStyle? deleteStyle = Theme.of(sheetContext)
            .textTheme
            .bodyLarge
            ?.copyWith(color: sheetTokens.error);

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
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: sheetTokens.error,
                  ),
                  title: Text('Delete message', style: deleteStyle),
                  onTap: () => Navigator.of(sheetContext).pop('delete'),
                ),
              const SizedBox(height: 8),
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
      messenger.showSnackBar(const SnackBar(content: Text('Message copied')));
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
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
          const SnackBar(
            content: Text('You no longer have access to this chat'),
          ),
        );
      });
    }

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.circleName,
              style: textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${circle?.memberCount ?? 0} members',
              style: textTheme.labelSmall?.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w400,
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (room.isLoading && room.messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(Gap.x16),
        children: List<Widget>.generate(
          4,
          (index) => _placeholderBubble(index.isEven),
        ),
      );
    }

    if (room.errorMessage != null && room.messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.x24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                room.errorMessage!,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              TextButton(onPressed: room.retry, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    if (room.messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.x24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('No messages yet', style: textTheme.titleLarge),
              const SizedBox(height: Gap.x4),
              Text(
                'Say hi to your circle.',
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            ],
          ),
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
      padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x8, Gap.x16, Gap.x12),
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
              DateChip(ChatDateLabel.label(info.message.createdAt, now)),
          ],
        );
      },
    );
  }

  Widget _placeholderBubble(bool mine) {
    final AppTokens tokens = context.tokens;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 200,
        height: 44,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  Widget _inputBar() {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x12, Gap.x16, Gap.x12),
        decoration: BoxDecoration(
          color: tokens.background,
          border: Border(top: BorderSide(color: tokens.border)),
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
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.inkMuted,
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
                      fillColor: tokens.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: tokens.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: tokens.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(
                          color: tokens.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Gap.x8),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, child) {
                    final bool empty = value.text.trim().isEmpty;
                    return IconButton.filled(
                      icon: const Icon(Icons.send_rounded, size: 20),
                      tooltip: 'Send message',
                      onPressed: empty ? null : _send,
                      style: IconButton.styleFrom(
                        backgroundColor: tokens.primary,
                        foregroundColor: tokens.onPrimary,
                        disabledBackgroundColor: tokens.surfaceMuted,
                        disabledForegroundColor: tokens.inkFaint,
                        minimumSize: const Size(48, 48),
                      ),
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
