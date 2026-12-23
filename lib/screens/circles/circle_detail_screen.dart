// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/circle.dart';
import '../../models/circle_member.dart';
import '../../providers/chat_provider.dart';
import '../../providers/circle_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../utils/date_keys.dart';
import '../../utils/leaderboard.dart';
import '../../widgets/app_card.dart';
import '../../widgets/circle_code_card.dart';
import '../../widgets/confirm_action_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/leaderboard_tile.dart';
import '../../widgets/online_guard.dart';
import '../../widgets/podium.dart';
import '../../widgets/section_header.dart';
import '../../widgets/user_avatar.dart';
import 'chat_screen.dart';

/// One circle's page: invite code, chat, leaderboard and member management.
class CircleDetailScreen extends StatefulWidget {
  const CircleDetailScreen({super.key, required this.circleId});

  final String circleId;

  @override
  State<CircleDetailScreen> createState() => _CircleDetailScreenState();
}

class _CircleDetailScreenState extends State<CircleDetailScreen> {
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    // Make sure the members stream is following the circle this page shows.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final CircleProvider provider = context.read<CircleProvider>();
      if (provider.selectedCircle?.id != widget.circleId) {
        provider.selectCircle(widget.circleId);
      }
    });
  }

  Circle? _findCircle(CircleProvider provider) {
    for (final Circle circle in provider.circles) {
      if (circle.id == widget.circleId) {
        return circle;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final CircleProvider provider = context.watch<CircleProvider>();
    final ChatProvider chatProvider = context.watch<ChatProvider>();
    final User? user = context.watch<User?>();
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Circle? circle = _findCircle(provider);

    // The owner deleted the circle, or removed this user while the page is open.
    if (circle == null && !provider.isLoading && !_closing) {
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          const SnackBar(content: Text('That circle is no longer available')),
        );
      });
    }

    final DateTime today = DateKeys.dateOnly(DateTime.now());
    final bool isOwner = circle != null && circle.isOwner(user?.uid ?? '');

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(toolbarHeight: 48, leading: const BackButton()),
      body: SafeArea(
        child: circle == null
            ? (provider.isLoading
                  ? ListView(
                      padding: const EdgeInsets.all(Insets.screenH),
                      children: [
                        Container(
                          height: 40,
                          width: 160,
                          decoration: BoxDecoration(
                            color: tokens.surfaceMuted,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink())
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  Insets.screenH,
                  Gap.x8,
                  Insets.screenH,
                  Gap.x40,
                ),
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          circle.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.displayLarge,
                        ),
                        const SizedBox(height: Gap.x4),
                        Text(
                          '${circle.memberCount} members',
                          style: textTheme.labelLarge?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.x20),
                  FadeSlideIn(index: 1, child: CircleCodeCard(code: circle.id)),
                  const SizedBox(height: Insets.listGap),
                  FadeSlideIn(
                    index: 2,
                    child: AppCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        leading: Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: tokens.inkMuted,
                        ),
                        title: Text(
                          'Circle chat',
                          style: textTheme.titleMedium,
                        ),
                        trailing: chatProvider.hasUnread(circle.id)
                            ? Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: tokens.primary,
                                  shape: BoxShape.circle,
                                ),
                              )
                            : Icon(
                                Icons.chevron_right_rounded,
                                color: tokens.inkFaint,
                              ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatScreen(
                                circleId: circle.id,
                                circleName: circle.name,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: Insets.section),
                  FadeSlideIn(
                    index: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionHeader('Leaderboard'),
                        _leaderboard(context, provider, user, today),
                        const SizedBox(height: Gap.x8),
                        Text(
                          "Streaks are reported by each member's phone and "
                          'may be a little out of date.',
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isOwner) ...[
                    const SizedBox(height: Insets.section),
                    FadeSlideIn(
                      index: 4,
                      child: _manageMembers(context, provider, circle),
                    ),
                  ],
                  const SizedBox(height: Insets.section),
                  FadeSlideIn(
                    index: 5,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () =>
                            _confirmAndRun(context, provider, circle, isOwner),
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.error,
                          minimumSize: const Size(48, 48),
                        ),
                        icon: Icon(
                          isOwner
                              ? Icons.delete_outline_rounded
                              : Icons.logout_rounded,
                          size: 20,
                        ),
                        label: Text(isOwner ? 'Delete circle' : 'Leave circle'),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _leaderboard(
    BuildContext context,
    CircleProvider provider,
    User? user,
    DateTime today,
  ) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (provider.membersLoading && provider.members.isEmpty) {
      return Container(
        height: 160,
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      );
    }

    if (provider.membersError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            provider.membersError!,
            style: textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
          TextButton(
            onPressed: provider.retry,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
            ),
            child: const Text('Try again'),
          ),
        ],
      );
    }

    final List<RankedMember> ranked = Leaderboard.rank(provider.members, today);
    if (ranked.isEmpty) {
      return Text(
        'No members yet.',
        style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
      );
    }

    final List<RankedMember> top = ranked.take(3).toList();
    final List<RankedMember> rest = ranked.skip(3).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
          child: Podium(top: top, myUid: user?.uid),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: Gap.x12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (int i = 0; i < rest.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  LeaderboardTile(
                    entry: rest[i],
                    isMe: rest[i].member.uid == user?.uid,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _manageMembers(
    BuildContext context,
    CircleProvider provider,
    Circle circle,
  ) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final List<CircleMember> others = provider.members
        .where((member) => member.uid != circle.ownerId)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Manage members'),
        AppCard(
          padding: EdgeInsets.zero,
          child: others.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Gap.x16),
                  child: Text(
                    'No other members yet.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < others.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                        leading: UserAvatar(
                          name: others[i].displayName,
                          size: 36,
                        ),
                        title: Text(
                          others[i].displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        trailing: IconButton(
                          tooltip: 'Remove from circle',
                          icon: Icon(
                            Icons.person_remove_rounded,
                            color: tokens.inkMuted,
                          ),
                          onPressed: () => _confirmRemoveMember(
                            context,
                            provider,
                            others[i],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _confirmRemoveMember(
    BuildContext context,
    CircleProvider provider,
    CircleMember member,
  ) async {
    if (!requireOnline(context, 'remove members')) {
      return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool confirmed = await confirmAction(
      context,
      title: 'Remove ${member.displayName}?',
      message:
          'They will leave the circle and will not be able to rejoin '
          'with the code.',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) {
      return;
    }

    final bool ok = await provider.removeMember(member.uid);
    if (!mounted) {
      return;
    }

    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.actionError ?? 'Something went wrong. Please try again.',
          ),
        ),
      );
      provider.clearActionError();
      return;
    }

    messenger.showSnackBar(
      SnackBar(content: Text('${member.displayName} was removed')),
    );
  }

  Future<void> _confirmAndRun(
    BuildContext context,
    CircleProvider provider,
    Circle circle,
    bool isOwner,
  ) async {
    if (!requireOnline(
      context,
      isOwner ? 'delete this circle' : 'leave this circle',
    )) {
      return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool confirmed = await confirmAction(
      context,
      title: isOwner ? 'Delete this circle?' : 'Leave this circle?',
      message: isOwner
          ? 'The circle and its leaderboard will be removed for everyone.'
          : 'You will disappear from its leaderboard. '
                'You can join again with the code.',
      confirmLabel: isOwner ? 'Delete' : 'Leave',
    );
    if (!confirmed || !mounted) {
      return;
    }

    final bool ok = isOwner
        ? await provider.deleteSelected()
        : await provider.leaveSelected();
    if (!mounted) {
      return;
    }

    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.actionError ?? 'Something went wrong. Please try again.',
          ),
        ),
      );
      provider.clearActionError();
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(isOwner ? 'Circle deleted' : 'You left the circle'),
      ),
    );
  }
}
