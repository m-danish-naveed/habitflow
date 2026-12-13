import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_tokens.dart';

/// Flat paper card: 1 px border, 18 px radius, optional tap ripple.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final BorderRadius radius = BorderRadius.circular(Radii.card);
    final ShapeBorder shape = RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: tokens.border),
    );

    final Widget content = Padding(padding: padding, child: child);

    return Material(
      color: color ?? tokens.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: content,
            ),
    );
  }
}
