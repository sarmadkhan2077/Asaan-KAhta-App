import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-011 – Pending Payments Widget: Overdue Customer Payments,
/// Upcoming Supplier Payments, Total Outstanding. Tapping a row should
/// navigate to the corresponding ledger — wired via [onPaymentTap].
class PendingPaymentsSection extends StatelessWidget {
  final List<PendingPayment> payments;
  final ValueChanged<PendingPayment> onPaymentTap;

  const PendingPaymentsSection({
    super.key,
    required this.payments,
    required this.onPaymentTap,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final total = payments.fold<double>(0, (sum, p) => sum + p.amount);

    return SectionCard(
      title: 'Pending Payments',
      trailing: Text('Total: ${currency.format(total)}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      child: Column(
        children: payments.map((p) {
          final isOverdue = p.dueDate.isBefore(DateTime.now());
          return InkWell(
            onTap: () => onPaymentTap(p),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Icon(
                    p.isReceivable ? Icons.call_received_rounded : Icons.call_made_rounded,
                    size: 16,
                    color: p.isReceivable ? AppColors.credit : AppColors.debit,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(p.partyName, style: const TextStyle(fontSize: 13)),
                  ),
                  Text(
                    currency.format(p.amount),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isOverdue ? 'Overdue' : DateFormat('d MMM').format(p.dueDate),
                    style: TextStyle(
                      fontSize: 11,
                      color: isOverdue ? AppColors.error : AppColors.textSecondary,
                      fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}