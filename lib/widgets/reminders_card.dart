import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/notification_service.dart';
import '../theme/app_tokens.dart';
import 'app_card.dart';
import 'primary_button.dart';

/// Reminder status, permission prompt and test buttons.
class RemindersCard extends StatefulWidget {
  const RemindersCard({super.key});

  @override
  State<RemindersCard> createState() => _RemindersCardState();
}

class _RemindersCardState extends State<RemindersCard>
    with WidgetsBindingObserver {
  bool _notificationsEnabled = false;
  bool _permissionDenied = false;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatus();
    _refreshPendingCount();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may change notification settings in the system and come back.
    if (state == AppLifecycleState.resumed) {
      _checkStatus();
      _refreshPendingCount();
    }
  }

  Future<void> _checkStatus() async {
    final NotificationService notifications = context
        .read<NotificationService>();
    final bool enabled = await notifications.areEnabled();
    if (!mounted) {
      return;
    }
    setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _refreshPendingCount() async {
    final NotificationService notifications = context
        .read<NotificationService>();
    final int count = await notifications.pendingReminderCount();
    if (!mounted) {
      return;
    }
    setState(() => _pendingCount = count);
  }

  Future<void> _enableNotifications() async {
    final NotificationService notifications = context
        .read<NotificationService>();

    await notifications.requestPermission();
    if (!mounted) {
      return;
    }

    // Always re-check: the permission may have been granted, or the system
    // dialog may not have appeared at all.
    final bool enabled = await notifications.areEnabled();
    if (!mounted) {
      return;
    }
    setState(() {
      _notificationsEnabled = enabled;
      _permissionDenied = !enabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Reminders', style: textTheme.titleLarge),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  _notificationsEnabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  color: _notificationsEnabled
                      ? tokens.success
                      : tokens.inkMuted,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _notificationsEnabled
                        ? 'Notifications are on'
                        : 'Notifications are off',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          if (!_notificationsEnabled) ...[
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Enable notifications',
              onPressed: _enableNotifications,
            ),
            if (_permissionDenied) ...[
              const SizedBox(height: 10),
              Text(
                'If no permission window appears, open your '
                'phone Settings > Apps > HabitFlow > '
                'Notifications and turn them on.',
                style: textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
              ),
            ],
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Scheduled reminders: $_pendingCount',
                  style: textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: _refreshPendingCount,
                child: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'If reminders do not arrive on your phone, allow '
            'auto-start and set battery usage for HabitFlow to '
            'unrestricted in your phone settings.',
            style: textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}
