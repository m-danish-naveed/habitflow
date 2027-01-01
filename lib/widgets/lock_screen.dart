import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/app_tokens.dart';
import 'brand_mark.dart';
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.screenH),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: BrandMark(size: 64)),
                const SizedBox(height: Gap.x32),
                Text(
                  'HabitFlow is locked',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                if (lock.message != null) ...[
                  const SizedBox(height: Gap.x12),
                  Text(
                    lock.message!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(color: tokens.error),
                  ),
                ],
                const SizedBox(height: Gap.x32),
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
