import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';

/// Theme choice page: System or Light.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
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
    final ColorScheme colors = Theme.of(context).colorScheme;

    return ListTile(
      key: ValueKey<String>('theme-${value.name}'),
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: selected
          ? Icon(Icons.check_rounded, color: colors.primary)
          : null,
      onTap: () => context.read<ThemeProvider>().setMode(value),
    );
  }
}
