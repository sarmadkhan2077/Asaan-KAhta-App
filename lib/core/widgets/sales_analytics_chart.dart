import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-007 – Sales Analytics chart (Daily/Weekly/Monthly).
/// FR-DASH-015 – Business Performance Chart period selector
/// (Daily/Weekly/Monthly/Yearly) reused here for the sales trend line.
/// Uses fl_chart's LineChart; updates automatically because [points]
/// comes from Riverpod state (FR-DASH-007: "update automatically when
/// data changes").
class SalesAnalyticsChart extends StatelessWidget {
  final List<ChartPoint> points;
  final ChartPeriod selectedPeriod;
  final ValueChanged<ChartPeriod> onPeriodChanged;

  const SalesAnalyticsChart({
    super.key,
    required this.points,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Sales Trend',
      trailing: _PeriodSelector(selected: selectedPeriod, onChanged: onPeriodChanged),
      child: SizedBox(
        height: 180,
        child: points.isEmpty
            ? const Center(child: Text('No sales data'))
            : LineChart(
          LineChartData(
            gridData: const FlGridData(show: true, drawVerticalLine: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= points.length) return const SizedBox();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(points[i].label,
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (int i = 0; i < points.length; i++)
                    FlSpot(i.toDouble(), points[i].value),
                ],
                isCurved: true,
                color: AppColors.primary,
                barWidth: 3,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.primary.withOpacity(0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final ChartPeriod selected;
  final ValueChanged<ChartPeriod> onChanged;
  const _PeriodSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButton<ChartPeriod>(
      value: selected,
      underline: const SizedBox(),
      isDense: true,
      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      items: ChartPeriod.values
          .map((p) => DropdownMenuItem(value: p, child: Text(_label(p))))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  String _label(ChartPeriod p) {
    switch (p) {
      case ChartPeriod.daily:
        return 'Daily';
      case ChartPeriod.weekly:
        return 'Weekly';
      case ChartPeriod.monthly:
        return 'Monthly';
      case ChartPeriod.yearly:
        return 'Yearly';
    }
  }
}