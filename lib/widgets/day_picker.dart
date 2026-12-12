import 'package:flutter/material.dart';

/// Seven circular day toggles: 1 = Monday ... 7 = Sunday.
class DayPicker extends StatelessWidget {
  const DayPicker({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    this.activeColor,
    this.errorText,
  });

  final List<int> selectedDays;
  final ValueChanged<List<int>> onChanged;
  final Color? activeColor;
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
    final ThemeData theme = Theme.of(context);
    final Color active = activeColor ?? theme.colorScheme.primary;
    final Color outline = theme.colorScheme.outline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List<Widget>.generate(7, (index) {
            final int day = index + 1;
            final bool isSelected = selectedDays.contains(day);

            return GestureDetector(
              onTap: () => _toggle(day),
              child: AnimatedContainer(
                key: ValueKey<String>('day-$day'),
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? active : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? active : outline,
                  ),
                ),
                child: Center(
                  child: Text(
                    _initials[index],
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isSelected
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        Row(
          children: [
            TextButton(
              onPressed: () => onChanged(const <int>[1, 2, 3, 4, 5, 6, 7]),
              child: const Text('Every day'),
            ),
            TextButton(
              onPressed: () => onChanged(const <int>[1, 2, 3, 4, 5]),
              child: const Text('Weekdays'),
            ),
          ],
        ),
        if (errorText != null)
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
