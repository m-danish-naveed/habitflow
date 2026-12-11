import 'package:flutter/material.dart';

/// Full-width main-action button.
/// Uses FilledButton so it inherits the theme set in app_theme.dart.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final IconData? buttonIcon = icon;

    // While loading the button is disabled, which also blocks double taps.
    final VoidCallback? effectiveOnPressed = isLoading ? null : onPressed;

    // Match the spinner to the button's normal text color so it stays visible.
    final Color spinnerColor =
        FilledButtonTheme.of(context).style?.foregroundColor?.resolve(
          <WidgetState>{},
        ) ??
        Theme.of(context).colorScheme.onPrimary;

    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: effectiveOnPressed,
        child: isLoading
            ? SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (buttonIcon != null) ...[
                    Icon(buttonIcon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}
