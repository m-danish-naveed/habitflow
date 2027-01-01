import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import '../theme/app_tokens.dart';
import '../utils/lock_timeout.dart';
import 'app_card.dart';

/// Security page card: app lock switch and lock-after options.
class AppLockCard extends StatelessWidget {
  const AppLockCard({super.key});

  Future<void> _toggle(BuildContext context, bool value) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final LockChangeResult result = await context
        .read<AppLockProvider>()
        .setEnabled(value);
    if (!context.mounted) {
      return;
    }

    if (result.message != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.message!)));
    } else if (result.changed) {
      messenger.showSnackBar(
        SnackBar(content: Text(value ? 'App lock is on' : 'App lock is off')),
      );
    }
  }

  Future<void> _changeTimeout(BuildContext context, LockTimeout value) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final LockChangeResult result = await context
        .read<AppLockProvider>()
        .setTimeout(value);
    if (!context.mounted) {
      return;
    }

    if (result.message != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.message!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLockProvider lock = context.watch<AppLockProvider>();
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            title: Text('App lock', style: textTheme.titleMedium),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Ask for fingerprint, face or phone PIN when opening HabitFlow.',
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            ),
            value: lock.enabled,
            onChanged: lock.isAuthenticating
                ? null
                : (value) => _toggle(context, value),
          ),
          if (lock.enabled) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Lock after',
                    style: textTheme.labelLarge?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<LockTimeout>(
                    segments: <ButtonSegment<LockTimeout>>[
                      for (final LockTimeout option in LockTimeout.values)
                        ButtonSegment<LockTimeout>(
                          value: option,
                          label: Text(
                            option.label,
                            key: ValueKey<String>('lock-${option.name}'),
                          ),
                        ),
                    ],
                    selected: <LockTimeout>{lock.timeout},
                    onSelectionChanged: (Set<LockTimeout> selection) {
                      _changeTimeout(context, selection.first);
                    },
                  ),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Text(
              'Protects the app screens on this phone. '
              'It does not encrypt your data.',
              style: textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}
