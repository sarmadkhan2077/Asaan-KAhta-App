import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import 'section_card.dart';

/// FR-DASH-010 – Cash Flow Summary: Cash Inflow, Cash Outflow,
/// Current Cash Balance, Daily Cash Flow Chart (represented here as a
/// simple inflow-vs-outflow bar comparison — the detailed daily chart
/// lives in the Cash Book module itself, this is the dashboard glance).
class CashFlowSection extends StatelessWidget {
  final double cashInflow;
  final double cashOutflow;
  final double currentBalance;

  const CashFlowSection({
    super.key,
    required this.cashInflow,
    required this.cashOutflow,
    required this.currentBalance,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final maxVal = (cashInflow > cashOutflow ? cashInflow : cashOutflow).clamp(1.0, double.infinity);

    return SectionCard(
      title: 'Cash Flow',
      trailing: Text(currency.format(currentBalance),
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
      child: Column(
        children: [
          _bar('Inflow', cashInflow, maxVal, AppColors.success),
          const SizedBox(height: 10),
          _bar('Outflow', cashOutflow, maxVal, AppColors.error),
        ],
      ),
    );
  }

  Widget _bar(String label, double value, double maxVal, Color color) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    return Row(
      children: [
        SizedBox(width: 52, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value / maxVal,
              minHeight: 14,
              backgroundColor: AppColors.background,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 78,
          child: Text(currency.format(value),
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              textAlign: TextAlign.right),
        ),
      ],
    );
  }
}