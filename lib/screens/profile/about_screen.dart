import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/brand_mark.dart';

/// Short project information.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x16,
            Insets.screenH,
            Gap.x40,
          ),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Wordmark(size: 30),
            ),
            const SizedBox(height: Gap.x24),
            Text(
              'A calmer way to keep going.',
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: Gap.x12),
            Text(
              'HabitFlow is a cloud-based habit tracker built with Flutter and '
              'Firebase for a Mobile Application Development project.',
              style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
