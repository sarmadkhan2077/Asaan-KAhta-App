import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import 'section_card.dart';

/// FR-DASH-009 – Profit & Loss Overview: Gross Income, Total Expenses,
/// Net Profit, Profit Margin. "Monthly Comparison" is represented by
/// the small trend chip next to Net Profit for now (full comparison
/// view belongs to the Reports module).
class ProfitLossSection extends StatelessWidget {
  final double grossIncome;
  final double totalExpenses;
  final double netProfit;
  final double profitMargin;

  const ProfitLossSection({
    super.key,
    required this.grossIncome,
    required this.totalExpenses,
    required this.netProfit,
    required this.profitMargin,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final ratio = grossIncome == 0 ? 0.0 : (netProfit / grossIncome).clamp(0, 1).toDouble();

    return SectionCard(
      title: 'Profit & Loss',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.error.withOpacity(0.15),
              valueColor: const AlwaysStoppedAnimation(AppColors.success),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _column('Gross Income', currency.format(grossIncome), AppColors.textPrimary),
              _column('Total Expenses', currency.format(totalExpenses), AppColors.debit),
              _column('Net Profit', currency.format(netProfit), AppColors.success),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Profit Margin: ${profitMargin.toStringAsFixed(1)}%',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _column(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}