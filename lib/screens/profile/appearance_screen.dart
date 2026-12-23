import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';

/// Theme choice page: System or Light.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(title: const Text('Appearance')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x16,
            Insets.screenH,
            Gap.x40,
          ),
          children: [
            Text(
              'Choose how HabitFlow looks on this phone.',
              style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: Gap.x20),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ThemeTile(
                    value: ThemeMode.system,
                    icon: Icons.brightness_auto_rounded,
                    title: 'System',
                    subtitle: 'Follow your phone setting',
                    selected: themeProvider.mode == ThemeMode.system,
                  ),
                  const Divider(height: 1),
                  _ThemeTile(
                    value: ThemeMode.light,
                    icon: Icons.light_mode_rounded,
                    title: 'Light',
                    subtitle: 'Always use the light theme',
                    selected: themeProvider.mode == ThemeMode.light,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.value,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
  });

  final ThemeMode value;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return ListTile(
      key: ValueKey<String>('theme-${value.name}'),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Gap.x16,
        vertical: 4,
      ),
      leading: Icon(icon, color: tokens.inkMuted),
      title: Text(title, style: textTheme.titleMedium),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_rounded, color: tokens.primary)
          : null,
      onTap: () => context.read<ThemeProvider>().setMode(value),
    );
  }
}
