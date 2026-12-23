import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_tokens.dart';

/// Seven compact rounded day toggles: 1 = Monday ... 7 = Sunday.
class DayPicker extends StatelessWidget {
  const DayPicker({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    this.errorText,
  });

  final List<int> selectedDays;
  final ValueChanged<List<int>> onChanged;
  final String? errorText;

  static const List<String> _initials = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  /// Adds or removes one day and always sends a new sorted list.
  void _toggle(int day) {
    final List<int> next = List<int>.from(selectedDays);
    if (next.contains(day)) {
      next.remove(day);
    } else {
      next.add(day);
    }
    next.sort();
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List<Widget>.generate(7, (index) {
            final int day = index + 1;
            final bool isSelected = selectedDays.contains(day);

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == 6 ? 0 : 6),
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: 'Day ${index + 1}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _toggle(day),
                    child: SizedBox(
                      height: 48,
                      child: Center(
                        child: AnimatedContainer(
                          key: ValueKey<String>('day-$day'),
                          duration: reducedMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          width: 40,
                          height: 42,
                          decoration: BoxDecoration(
                            color: isSelected ? tokens.primary : tokens.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? tokens.primary
                                  : tokens.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _initials[index],
                            style: textTheme.labelLarge?.copyWith(
                              color: isSelected ? tokens.onPrimary : tokens.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: Gap.x4),
        Row(
          children: [
            TextButton(
              onPressed: () => onChanged(const <int>[1, 2, 3, 4, 5, 6, 7]),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Every day'),
            ),
            const SizedBox(width: Gap.x4),
            TextButton(
              onPressed: () => onChanged(const <int>[1, 2, 3, 4, 5]),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: Gap.x8),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Weekdays'),
            ),
          ],
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.x4),
            child: Text(
              errorText!,
              style: textTheme.bodySmall?.copyWith(color: tokens.error),
            ),
          ),
      ],
    );
  }
}
