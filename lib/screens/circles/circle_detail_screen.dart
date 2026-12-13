// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/circle.dart';
import '../../models/circle_member.dart';
import '../../providers/chat_provider.dart';
import '../../providers/circle_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_keys.dart';
import '../../utils/leaderboard.dart';
import '../../widgets/circle_code_card.dart';
import '../../widgets/confirm_action_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/leaderboard_tile.dart';
import '../../widgets/online_guard.dart';
import '../../widgets/podium.dart';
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
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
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
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              circle?.name ?? 'Circle',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${circle?.memberCount ?? 0} members',
              style: textTheme.labelSmall?.copyWith(color: subtitleColor),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: circle == null
            ? const SizedBox.shrink()
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: CircleCodeCard(code: circle.id),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 1,
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatScreen(
                                circleId: circle.id,
                                circleName: circle.name,
                              ),
                            ),
                          );
                        },
                        icon: Badge(
                          isLabelVisible: chatProvider.hasUnread(circle.id),
                          child: const Icon(Icons.chat_bubble_rounded),
                        ),
                        label: const Text('Circle chat'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeSlideIn(
                    index: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Leaderboard',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _leaderboard(context, provider, user, today),
                        const SizedBox(height: 8),
                        Text(
                          "Streaks are reported by each member's phone and "
                          'may be a little out of date.',
                          style: textTheme.bodySmall?.copyWith(
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isOwner) ...[
                    FadeSlideIn(
                      index: 3,
                      child: _manageMembersCard(context, provider, circle),
                    ),
                    const SizedBox(height: 24),
                  ],
                  FadeSlideIn(
                    index: 4,
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _confirmAndRun(context, provider, circle, isOwner),
                        icon: Icon(
                          isOwner
                              ? Icons.delete_outline_rounded
                              : Icons.logout_rounded,
                        ),
                        label: Text(
                          isOwner ? 'Delete circle' : 'Leave circle',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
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
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    if (provider.membersLoading && provider.members.isEmpty) {
      return Container(
        height: 160,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
        ),
      );
    }

    if (provider.membersError != null) {
      return Column(
        children: [
          Text(
            provider.membersError!,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: subtitleColor),
          ),
          TextButton(
            onPressed: provider.retry,
            child: const Text('Try again'),
          ),
        ],
      );
    }

    final List<RankedMember> ranked = Leaderboard.rank(
      provider.members,
      today,
    );
    if (ranked.isEmpty) {
      return Text(
        'No members yet.',
        style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
      );
    }

    final List<RankedMember> top = ranked.take(3).toList();
    final List<RankedMember> rest = ranked.skip(3).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Podium(top: top, myUid: user?.uid),
        if (rest.isNotEmpty) const SizedBox(height: 12),
        for (final RankedMember entry in rest)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LeaderboardTile(
              entry: entry,
              isMe: entry.member.uid == user?.uid,
            ),
          ),
      ],
    );
  }

  Widget _manageMembersCard(
    BuildContext context,
    CircleProvider provider,
    Circle circle,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final ColorScheme colors = Theme.of(context).colorScheme;

    final List<CircleMember> others = provider.members
        .where((member) => member.uid != circle.ownerId)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Manage members',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (others.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No other members yet.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: subtitleColor,
                  ),
                ),
              )
            else
              for (final CircleMember member in others)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: Text(
                      member.displayName.isEmpty
                          ? '?'
                          : member.displayName[0].toUpperCase(),
                      style: textTheme.labelLarge?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove from circle',
                    icon: const Icon(Icons.person_remove_rounded),
                    onPressed: () =>
                        _confirmRemoveMember(context, provider, member),
                  ),
                ),
          ],
        ),
      ),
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
      message: 'They will leave the circle and will not be able to rejoin '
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
      SnackBar(content: Text(isOwner ? 'Circle deleted' : 'You left the circle')),
    );
  }
}
