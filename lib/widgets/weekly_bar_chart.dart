import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/date_keys.dart';
import '../utils/weekly_stats.dart';

/// Seven-day completion chart.
/// The numbers come from WeeklyStats; this widget only draws them.
class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({super.key, required this.days, required this.today});

  final List<DayStat> days;
  final DateTime today;

  static const List<String> _weekdayInitials = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final DateTime todayDate = DateKeys.dateOnly(today);

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: 100,
          alignment: BarChartAlignment.spaceAround,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              // fl_chart 1.x uses getTooltipColor.
              getTooltipColor: (_) => colors.surfaceContainerHighest,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final DayStat day = days[group.x];
                final String text;
                if (day.scheduled > 0) {
                  text = '${day.done} of ${day.scheduled} done';
                } else if (day.isFuture) {
                  text = 'Upcoming';
                } else {
                  text = 'Nothing scheduled';
                }

                return BarTooltipItem(
                  text,
                  theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurface,
                      ) ??
                      TextStyle(color: colors.onSurface),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 50,
                reservedSize: 34,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${value.toInt()}%',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= days.length) {
                    return const SizedBox.shrink();
                  }

                  final bool isToday = days[index].date == todayDate;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _weekdayInitials[index],
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isToday
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        fontWeight: isToday
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 50,
            getDrawingHorizontalLine: (value) {
              if (value == 0) {
                return const FlLine(color: Colors.transparent, strokeWidth: 0);
              }
              return FlLine(
                color: colors.outlineVariant.withValues(alpha: 0.4),
                strokeWidth: 1,
              );
            },
          ),
          borderData: FlBorderData(show: false),
          barGroups: List<BarChartGroupData>.generate(days.length, (index) {
            final DayStat day = days[index];
            // Future and unscheduled days show only the faint track.
            final double value = day.isFuture ? 0 : (day.rate ?? 0) * 100;
            final Color barColor = day.rate == 1.0
                ? AppColors.success
                : colors.primary;

            return BarChartGroupData(
              x: index,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: value,
                  width: 18,
                  color: barColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: 100,
                    color: colors.onSurface.withValues(alpha: 0.06),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
