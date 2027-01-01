import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/connectivity_provider.dart';
import '../theme/app_tokens.dart';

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
      curve: Curves.easeOutCubic,
      child: _banner(context, state),
    );
  }

  Widget _banner(BuildContext context, BannerState state) {
    if (state == BannerState.hidden) {
      return const SizedBox(width: double.infinity);
    }

    final AppTokens tokens = context.tokens;
    final bool offline = state == BannerState.offline;
    final Color tint = offline ? tokens.warning : tokens.success;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: tint.withValues(alpha: 0.16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                offline ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
                size: 18,
                color: tint,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  offline
                      ? "You're offline. Changes will sync when you're back online."
                      : 'Back online',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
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
