import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/circle_code.dart';

/// Shows the invite code with a copy button.
class CircleCodeCard extends StatelessWidget {
  const CircleCodeCard({super.key, required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) {
      return;
    }
    messenger.showSnackBar(const SnackBar(content: Text('Code copied')));
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Invite code',
                        style: textTheme.labelLarge?.copyWith(
                          color: subtitleColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CircleCode.format(code),
                        style: textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 4,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy code',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => _copy(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Friends enter this code under "Join with a code".',
              style: textTheme.bodySmall?.copyWith(color: subtitleColor),
            ),
          ],
        ),
      ),
    );
  }
}
