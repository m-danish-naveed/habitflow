// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/circle.dart';
import '../../models/circle_member.dart';
import '../../providers/chat_provider.dart';
import '../../providers/circle_provider.dart';
import '../../providers/circle_stats_coordinator.dart';
import '../../theme/app_colors.dart';
import '../../utils/date_keys.dart';
import '../../utils/leaderboard.dart';
import '../../widgets/circle_code_card.dart';
import '../../widgets/circle_sheets.dart';
import '../../widgets/confirm_action_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/leaderboard_tile.dart';
import '../../widgets/podium.dart';
import '../../widgets/primary_button.dart';
import 'chat_screen.dart';

/// Circle tab: invite code and leaderboard for a private circle.
class CircleScreen extends StatefulWidget {
  const CircleScreen({super.key});

  @override
  State<CircleScreen> createState() => _CircleScreenState();
}

class _CircleScreenState extends State<CircleScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A new day (or a return from the background) means fresh stats.
    if (state == AppLifecycleState.resumed) {
      context.read<CircleStatsCoordinator>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final CircleProvider provider = context.watch<CircleProvider>();
    final User? user = context.watch<User?>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime today = DateKeys.dateOnly(DateTime.now());

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Circle',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (provider.circles.isNotEmpty)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    onSelected: (value) {
                      if (value == 'create') {
                        showCreateCircleSheet(context);
                      } else if (value == 'join') {
                        showJoinCircleSheet(context);
                      }
                    },
                    itemBuilder: (_) => const <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        value: 'create',
                        child: Text('Create circle'),
                      ),
                      PopupMenuItem<String>(
                        value: 'join',
                        child: Text('Join with a code'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            ..._buildBody(context, provider, user, today),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody(
    BuildContext context,
    CircleProvider provider,
    User? user,
    DateTime today,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final ChatProvider chatProvider = context.watch<ChatProvider>();

    if (provider.isLoading && provider.circles.isEmpty) {
      return <Widget>[
        _placeholder(context, 120),
        const SizedBox(height: 16),
        _placeholder(context, 220),
      ];
    }

    if (provider.errorMessage != null && provider.circles.isEmpty) {
      return <Widget>[
        const SizedBox(height: 32),
        Icon(Icons.cloud_off_rounded, size: 40, color: subtitleColor),
        const SizedBox(height: 12),
        Text(
          provider.errorMessage!,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: provider.retry,
          child: const Text('Try again'),
        ),
      ];
    }

    if (provider.circles.isEmpty) {
      return <Widget>[
        const SizedBox(height: 48),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: AppColors.primary,
              size: 44,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Stay motivated together',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          "Create a private circle and share its code, or join a friend's circle.",
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Create a circle',
          onPressed: () => showCreateCircleSheet(context),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => showJoinCircleSheet(context),
          child: const Text('Join with a code'),
        ),
      ];
    }

    final List<Widget> children = <Widget>[];
    int section = 0;

    if (provider.circles.length > 1) {
      children.add(
        FadeSlideIn(
          index: section++,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final Circle circle in provider.circles)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Badge(
                      smallSize: 8,
                      isLabelVisible: chatProvider.hasUnread(circle.id),
                      child: ChoiceChip(
                        label: Text(circle.name),
                        selected: provider.selectedCircle?.id == circle.id,
                        onSelected: (_) => provider.selectCircle(circle.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      children.add(const SizedBox(height: 12));
    }

    final Circle? selected = provider.selectedCircle;
    if (selected == null) {
      return children;
    }

    children.add(
      FadeSlideIn(
        index: section++,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selected.name,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${selected.memberCount} of ${Circle.maxMembers} members',
                      style: textTheme.bodySmall?.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CircleCodeCard(code: selected.id),
              ],
            ),
          ),
        ),
      ),
    );
    children.add(
      FadeSlideIn(
        index: section++,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChatScreen(
                    circleId: selected.id,
                    circleName: selected.name,
                  ),
                ),
              );
            },
            icon: Badge(
              isLabelVisible: chatProvider.hasUnread(selected.id),
              child: const Icon(Icons.chat_bubble_rounded),
            ),
            label: const Text('Circle chat'),
          ),
        ),
      ),
    );
    children.add(const SizedBox(height: 16));

    children.add(
      FadeSlideIn(
        index: section++,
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
              "Streaks are reported by each member's phone and may be a "
              'little out of date.',
              style: textTheme.bodySmall?.copyWith(color: subtitleColor),
            ),
          ],
        ),
      ),
    );
    children.add(const SizedBox(height: 24));

    if (selected.isOwner(user?.uid ?? '')) {
      children.add(
        FadeSlideIn(
          index: section++,
          child: _manageMembersCard(context, provider, selected, user),
        ),
      );
      children.add(const SizedBox(height: 24));
    }

    children.add(
      FadeSlideIn(
        index: section++,
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _confirmAndRun(context, provider, selected, user),
            icon: Icon(
              selected.isOwner(user?.uid ?? '')
                  ? Icons.delete_outline_rounded
                  : Icons.logout_rounded,
            ),
            label: Text(
              selected.isOwner(user?.uid ?? '')
                  ? 'Delete circle'
                  : 'Leave circle',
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
    );

    return children;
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
      return _placeholder(context, 160);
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
    User? user,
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

  Widget _placeholder(BuildContext context, double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
    );
  }

  Future<void> _confirmAndRun(
    BuildContext context,
    CircleProvider provider,
    Circle circle,
    User? user,
  ) async {
    final bool isOwner = circle.isOwner(user?.uid ?? '');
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
