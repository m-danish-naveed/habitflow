// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';

/// Profile tab. Settings, theme choice and full reminder options arrive in
/// Phase 6; for now it holds the account row and the reminder test card.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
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

  Future<void> _refreshPendingCount() async {
    final NotificationService notifications = context
        .read<NotificationService>();
    final int count = await notifications.pendingReminderCount();
    if (!mounted) {
      return;
    }
    setState(() => _pendingCount = count);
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

  Future<void> _sendNow() async {
    final NotificationService notifications = context
        .read<NotificationService>();
    await notifications.showNow(
      title: 'HabitFlow test',
      body: 'Notifications are working.',
    );
  }

  Future<void> _scheduleTest() async {
    final NotificationService notifications = context
        .read<NotificationService>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    await notifications.scheduleTestIn(const Duration(minutes: 1));
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Scheduled. You can lock your phone now. '
          'It can arrive a few minutes late.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? user = context.watch<User?>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final String displayName = user?.displayName?.trim() ?? '';

    // Fall back so the avatar and title are never empty.
    final String name = displayName.isEmpty ? 'HabitFlow user' : displayName;
    final String initial = name[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    initial,
                    style: textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(name, style: textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
                ),
                const SizedBox(height: 24),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.logout_rounded),
                    title: const Text('Log out'),
                    onTap: () => context.read<AuthProvider>().logout(),
                  ),
                ),
                const SizedBox(height: 16),
                // Expanded into full settings in Phase 6.
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Reminders',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Icon(
                              _notificationsEnabled
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_off_rounded,
                              color: _notificationsEnabled
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _notificationsEnabled
                                  ? 'Notifications are on'
                                  : 'Notifications are off',
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        if (!_notificationsEnabled) ...[
                          const SizedBox(height: 16),
                          PrimaryButton(
                            label: 'Enable notifications',
                            onPressed: _enableNotifications,
                          ),
                          if (_permissionDenied) ...[
                            const SizedBox(height: 8),
                            Text(
                              'If no permission window appears, open your '
                              'phone Settings > Apps > HabitFlow > '
                              'Notifications and turn them on.',
                              style: textTheme.bodySmall?.copyWith(
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: _notificationsEnabled ? _sendNow : null,
                          child: const Text('Send test notification now'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _notificationsEnabled
                              ? _scheduleTest
                              : null,
                          child: const Text('Send test in 1 minute'),
                        ),
                        const SizedBox(height: 12),
                        // Helps verify the schedule; becomes a Phase 6 setting.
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
                        const SizedBox(height: 12),
                        Text(
                          'If reminders do not arrive on your phone, allow '
                          'auto-start and set battery usage for HabitFlow to '
                          'unrestricted in your phone settings.',
                          style: textTheme.bodySmall?.copyWith(
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
