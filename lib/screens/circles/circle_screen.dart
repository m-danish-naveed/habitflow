import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/circle.dart';
import '../../providers/chat_provider.dart';
import '../../providers/circle_provider.dart';
import '../../providers/circle_stats_coordinator.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../utils/avatar_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/circle_sheets.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/illustrations.dart';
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x20,
            Insets.screenH,
            Gap.x40,
          ),
          children: [
            Text('Circle', style: textTheme.headlineMedium),
            const SizedBox(height: Gap.x20),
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (provider.isLoading && provider.circles.isEmpty) {
      return <Widget>[
        _placeholder(context, 120),
        const SizedBox(height: Gap.x16),
        _placeholder(context, 180),
      ];
    }

    if (provider.errorMessage != null && provider.circles.isEmpty) {
      return <Widget>[
        const SizedBox(height: Gap.x16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.cloud_off_rounded, size: 28, color: tokens.inkMuted),
              const SizedBox(height: Gap.x12),
              Text(provider.errorMessage!, style: textTheme.bodyMedium),
              const SizedBox(height: Gap.x4),
              TextButton(
                onPressed: provider.retry,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
                ),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ];
    }

    if (provider.circles.isEmpty) {
      return <Widget>[
        const SizedBox(height: Gap.x16),
        const Align(
          alignment: Alignment.centerLeft,
          child: OnboardingIllustration(variant: 2, size: 132),
        ),
        const SizedBox(height: Gap.x24),
        Text(
          'Habits are easier with company.',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: Gap.x8),
        Text(
          "Create a private circle and share its code, or join a friend's circle.",
          style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
        ),
        const SizedBox(height: Gap.x24),
        PrimaryButton(
          label: 'Create a circle',
          onPressed: () {
            if (!requireOnline(context, 'create a circle')) {
              return;
            }
            showCreateCircleSheet(context);
          },
        ),
        const SizedBox(height: Gap.x12),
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
          const SizedBox(width: Gap.x8),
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
      const SizedBox(height: Gap.x16),
      for (int i = 0; i < provider.circles.length; i++) ...[
        FadeSlideIn(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: Insets.listGap),
            child: _circleTile(
              context,
              provider,
              chatProvider,
              provider.circles[i],
            ),
          ),
        ),
      ],
    ];
  }

  Widget _circleTile(
    BuildContext context,
    CircleProvider provider,
    ChatProvider chatProvider,
    Circle circle,
  ) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool unread = chatProvider.hasUnread(circle.id);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: () {
        provider.selectCircle(circle.id);
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CircleDetailScreen(circleId: circle.id),
          ),
        );
      },
      child: Row(
        children: [
          _CircleAvatarStack(memberIds: circle.memberIds, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  circle.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${circle.memberCount} of ${Circle.maxMembers} members',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (unread)
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: tokens.primary,
                shape: BoxShape.circle,
              ),
            )
          else
            Icon(Icons.chevron_right_rounded, color: tokens.inkFaint),
        ],
      ),
    );
  }

  Widget _placeholder(BuildContext context, double height) {
    final AppTokens tokens = context.tokens;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
    );
  }
}

/// Three overlapping member discs built from stable avatar colours.
class _CircleAvatarStack extends StatelessWidget {
  const _CircleAvatarStack({required this.memberIds, required this.size});

  final List<String> memberIds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final List<String> ids = memberIds.take(3).toList();
    if (ids.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.person_rounded,
          size: size * 0.55,
          color: tokens.inkMuted,
        ),
      );
    }

    final double step = size * 0.58;
    final double width = size + step * (ids.length - 1);
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          for (int i = ids.length - 1; i >= 0; i--)
            Positioned(
              left: i * step,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: AvatarColors.colorFor(ids[i]),
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.surface, width: 2),
                ),
                child: Icon(
                  Icons.person_rounded,
                  size: size * 0.52,
                  color: LightPalette.surface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
