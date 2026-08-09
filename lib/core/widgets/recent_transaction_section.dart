import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-006 – Recent Transactions.
/// Each row is tappable (per the requirement "Users shall be able to
/// open transaction details by tapping a transaction") — wired to
/// [onTransactionTap] so the screen can push a detail route later.
class RecentTransactionsSection extends StatelessWidget {
  final List<TransactionData> transactions;
  final ValueChanged<TransactionData> onTransactionTap;
  final VoidCallback onSeeAll;

  const RecentTransactionsSection({
    super.key,
    required this.transactions,
    required this.onTransactionTap,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final timeFormat = DateFormat('h:mm a');

    return SectionCard(
      title: 'Recent Transactions',
      onSeeAll: onSeeAll,
      child: Column(
        children: transactions.map((txn) {
          final icon = _iconForType(txn.type);
          final statusColor = _colorForStatus(txn.status);

          return InkWell(
            onTap: () => onTransactionTap(txn),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(icon, size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(txn.partyName,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        Text('${txn.type} · ${timeFormat.format(txn.dateTime)}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(currency.format(txn.amount),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      Text(txn.status,
                          style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'Sale':
        return Icons.point_of_sale_rounded;
      case 'Purchase':
        return Icons.shopping_bag_outlined;
      case 'Payment':
        return Icons.payments_outlined;
      case 'Expense':
        return Icons.receipt_long_outlined;
      default:
        return Icons.swap_horiz_rounded;
    }
  }

  Color _colorForStatus(String status) {
    switch (status) {
      case 'Paid':
        return AppColors.success;
      case 'Overdue':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }
}