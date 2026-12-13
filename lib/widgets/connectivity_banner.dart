import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/connectivity_provider.dart';
import '../theme/app_colors.dart';

/// Thin bar shown when the phone loses or regains connectivity.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final BannerState state = context.select<ConnectivityProvider, BannerState>(
      (provider) => provider.bannerState,
    );
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSize(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: _banner(context, state),
    );
  }

  Widget _banner(BuildContext context, BannerState state) {
    if (state == BannerState.hidden) {
      return const SizedBox(width: double.infinity);
    }

    final bool offline = state == BannerState.offline;
    final Color tint = offline ? AppColors.warning : AppColors.success;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: tint.withValues(alpha: 0.2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                offline
                    ? Icons.cloud_off_rounded
                    : Icons.cloud_done_rounded,
                size: 18,
                color: tint,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  offline
                      ? "You're offline. Changes will sync when you're back online."
                      : 'Back online',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
