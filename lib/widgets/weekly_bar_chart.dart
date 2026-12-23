import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../utils/date_keys.dart';
import '../utils/weekly_stats.dart';

/// Seven-day completion chart with thin rounded bars and faint tracks.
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
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTime todayDate = DateKeys.dateOnly(today);

    return SizedBox(
      height: 176,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: 100,
          alignment: BarChartAlignment.spaceAround,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => tokens.ink,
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
                  textTheme.labelSmall?.copyWith(color: tokens.background) ??
                      TextStyle(color: tokens.background),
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
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  if (value != 0 && value != 50 && value != 100) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      '${value.toInt()}',
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.inkMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final int index = value.toInt();
                  if (index < 0 || index >= days.length) {
                    return const SizedBox.shrink();
                  }

                  final bool isToday = days[index].date == todayDate;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _weekdayInitials[index],
                      style: textTheme.labelSmall?.copyWith(
                        color: isToday ? tokens.primary : tokens.inkMuted,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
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
                color: tokens.border.withValues(alpha: 0.7),
                strokeWidth: 1,
              );
            },
          ),
          borderData: FlBorderData(show: false),
          barGroups: List<BarChartGroupData>.generate(days.length, (index) {
            final DayStat day = days[index];
            // Future and unscheduled days show only the faint track.
            final double value = day.isFuture ? 0 : (day.rate ?? 0) * 100;
            final bool isToday = day.date == todayDate;
            final Color barColor = day.rate == 1.0
                ? tokens.success
                : isToday
                ? tokens.primary
                : tokens.primary.withValues(alpha: 0.6);

            return BarChartGroupData(
              x: index,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: value,
                  width: 14,
                  color: barColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(7),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: 100,
                    color: tokens.surfaceMuted,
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
