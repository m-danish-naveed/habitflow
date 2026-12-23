// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_lock_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../utils/lock_timeout.dart';
import '../../widgets/app_card.dart';
import '../../widgets/edit_name_sheet.dart';
import '../../widgets/online_guard.dart';
import '../../widgets/user_avatar.dart';
import 'about_screen.dart';
import 'appearance_screen.dart';
import 'notifications_screen.dart';
import 'security_screen.dart';

/// Profile tab: identity header, one grouped settings list and log out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = context.watch<User?>();
    final ProfileProvider profileProvider = context.watch<ProfileProvider>();
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();
    final AppLockProvider appLock = context.watch<AppLockProvider>();
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final String name = profileProvider.displayName(user).trim();
    final String displayName = name.isEmpty ? 'HabitFlow user' : name;
    final String themeLabel = themeProvider.mode == ThemeMode.light
        ? 'Light'
        : 'System';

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
            Row(
              children: [
                UserAvatar(name: displayName, size: 72),
                const SizedBox(width: Gap.x16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineMedium,
                      ),
                      const SizedBox(height: Gap.x4),
                      Text(
                        user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit name',
                  icon: const Icon(Icons.edit_outlined),
                  style: IconButton.styleFrom(
                    foregroundColor: tokens.inkMuted,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () {
                    if (!requireOnline(context, 'change your name')) {
                      return;
                    }
                    showEditNameSheet(context);
                  },
                ),
              ],
            ),
            const SizedBox(height: Insets.section),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SectionLabel('Appearance'),
                  _SettingsRow(
                    title: 'Appearance',
                    subtitle: themeLabel,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AppearanceScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  const _SectionLabel('Security'),
                  _SettingsRow(
                    title: 'Security',
                    subtitle: appLock.enabled
                        ? 'App lock on \u00b7 ${appLock.timeout.label}'
                        : 'App lock off',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SecurityScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  const _SectionLabel('Reminders'),
                  _SettingsRow(
                    title: 'Notifications',
                    subtitle: 'Reminders and permissions',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  const _SectionLabel('About'),
                  _SettingsRow(
                    title: 'About',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AboutScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.x16),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => context.read<AuthProvider>().logout(),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.error,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Log out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x4),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(color: tokens.inkMuted),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.title, required this.onTap, this.subtitle});

  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Gap.x16,
        vertical: 2,
      ),
      title: Text(title, style: textTheme.titleMedium),
      subtitle: subtitle == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle!,
                style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
              ),
            ),
      trailing: Icon(Icons.chevron_right_rounded, color: tokens.inkFaint),
      onTap: onTap,
    );
  }
}
