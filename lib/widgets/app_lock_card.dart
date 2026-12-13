import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import '../utils/lock_timeout.dart';

/// Security card on the Profile tab.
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
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Text(
              'Security',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            title: const Text('App lock'),
            subtitle: const Text(
              'Ask for fingerprint, face or phone PIN when opening HabitFlow.',
            ),
            value: lock.enabled,
            onChanged: lock.isAuthenticating
                ? null
                : (value) => _toggle(context, value),
          ),
          if (lock.enabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Lock after',
                    style: textTheme.labelLarge?.copyWith(
                      color: subtitleColor,
                    ),
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 12),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Text(
              'Protects the app screens on this phone. '
              'It does not encrypt your data.',
              style: textTheme.bodySmall?.copyWith(color: subtitleColor),
            ),
          ),
        ],
      ),
    );
  }
}
