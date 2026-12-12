import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';

/// Theme choice: System, Light or Dark.
class AppearanceCard extends StatelessWidget {
  const AppearanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeProvider themeProvider = context.watch<ThemeProvider>();
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Appearance',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<ThemeMode>(
              segments: const <ButtonSegment<ThemeMode>>[
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  label: Text(
                    'System',
                    key: ValueKey<String>('theme-system'),
                  ),
                  icon: Icon(Icons.brightness_auto_rounded),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  label: Text(
                    'Light',
                    key: ValueKey<String>('theme-light'),
                  ),
                  icon: Icon(Icons.light_mode_rounded),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  label: Text(
                    'Dark',
                    key: ValueKey<String>('theme-dark'),
                  ),
                  icon: Icon(Icons.dark_mode_rounded),
                ),
              ],
              selected: <ThemeMode>{themeProvider.mode},
              onSelectionChanged: (Set<ThemeMode> selection) {
                context.read<ThemeProvider>().setMode(selection.first);
              },
            ),
          ],
        ),
      ),
    );
  }
}
