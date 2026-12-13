import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/circle.dart';
import '../../providers/chat_provider.dart';
import '../../providers/circle_provider.dart';
import '../../providers/circle_stats_coordinator.dart';
import '../../theme/app_colors.dart';
import '../../widgets/circle_sheets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/online_guard.dart';
import '../../widgets/primary_button.dart';
import 'circle_detail_screen.dart';

/// Circle tab: your circles, plus ways to create or join another.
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
    final ChatProvider chatProvider = context.watch<ChatProvider>();
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Circle',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ..._buildBody(context, provider, chatProvider),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody(
    BuildContext context,
    CircleProvider provider,
    ChatProvider chatProvider,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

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
          onPressed: () {
            if (!requireOnline(context, 'create a circle')) {
              return;
            }
            showCreateCircleSheet(context);
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () {
            if (!requireOnline(context, 'join a circle')) {
              return;
            }
            showJoinCircleSheet(context);
          },
          child: const Text('Join with a code'),
        ),
      ];
    }

    return <Widget>[
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                if (!requireOnline(context, 'join a circle')) {
                  return;
                }
                showJoinCircleSheet(context);
              },
              icon: const Icon(Icons.group_add_rounded, size: 18),
              label: const Text(
                'Join circle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                if (!requireOnline(context, 'create a circle')) {
                  return;
                }
                showCreateCircleSheet(context);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'New circle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      FadeSlideIn(
        index: 0,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (int i = 0; i < provider.circles.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _circleTile(context, provider, chatProvider, provider.circles[i]),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  Widget _circleTile(
    BuildContext context,
    CircleProvider provider,
    ChatProvider chatProvider,
    Circle circle,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onTap: () {
        provider.selectCircle(circle.id);
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CircleDetailScreen(circleId: circle.id),
          ),
        );
      },
      leading: CircleAvatar(
        backgroundColor: AppColors.primary,
        child: Text(
          circle.name.isEmpty ? '?' : circle.name[0].toUpperCase(),
          style: textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(
        circle.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text('${circle.memberCount} of ${Circle.maxMembers} members'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Badge(
            isLabelVisible: chatProvider.hasUnread(circle.id),
            child: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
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
}
