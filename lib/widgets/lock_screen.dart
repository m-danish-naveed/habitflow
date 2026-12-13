import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import '../theme/app_colors.dart';
import 'primary_button.dart';

/// Full-screen lock shown above the Navigator.
/// It must not use widgets that need an Overlay ancestor (Tooltip, TextField,
/// DropdownButton, popup menus).
class LockScreen extends StatelessWidget {
  const LockScreen({super.key, required this.onUnlock});

  final Future<void> Function() onUnlock;

  @override
  Widget build(BuildContext context) {
    final AppLockProvider lock = context.watch<AppLockProvider>();
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final Color subtitleColor = theme.colorScheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'HabitFlow is locked',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Unlock to continue',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: subtitleColor,
                  ),
                ),
                if (lock.message != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    lock.message!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Unlock',
                  icon: Icons.fingerprint_rounded,
                  isLoading: lock.isAuthenticating,
                  onPressed: () => onUnlock(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
