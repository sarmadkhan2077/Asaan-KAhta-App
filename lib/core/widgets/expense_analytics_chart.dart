import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-008 – Expense Analytics: category-wise breakdown shown as a
/// pie chart, plus a legend listing the highest expense category first
/// (matches "Highest Expense Category" requirement).
class ExpenseAnalyticsChart extends StatelessWidget {
  final List<ExpenseCategory> categories;
  const ExpenseAnalyticsChart({super.key, required this.categories});

  static const _palette = [
    AppColors.primary,
    AppColors.secondary,
    AppColors.warning,
    AppColors.debit,
    Color(0xFF7E57C2),
  ];

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final sorted = [...categories]..sort((a, b) => b.amount.compareTo(a.amount));
    final total = categories.fold<double>(0, (sum, c) => sum + c.amount);

    return SectionCard(
      title: 'Expense Breakdown',
      child: Row(
        children: [
          SizedBox(
            height: 140,
            width: 140,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 32,
                sections: [
                  for (int i = 0; i < sorted.length; i++)
                    PieChartSectionData(
                      value: sorted[i].amount,
                      color: _palette[i % _palette.length],
                      title: '',
                      radius: 22,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < sorted.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 9, height: 9,
                          decoration: BoxDecoration(
                            color: _palette[i % _palette.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            sorted[i].name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: i == 0 ? FontWeight.bold : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${total == 0 ? 0 : (sorted[i].amount / total * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Text('Total: ${currency.format(total)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}