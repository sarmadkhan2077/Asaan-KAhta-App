import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../feature/ledger/ledger_models.dart';

/// Renders one row of a Customer or Supplier ledger (FR-CUST-005 /
/// FR-SUP-005): description, date, credit shown in green, debit in
/// red, plus the running balance after that entry.
class LedgerEntryTile extends StatelessWidget {
  final LedgerEntry entry;
  const LedgerEntryTile({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final isCredit = entry.type == LedgerEntryType.credit;
    final color = isCredit ? AppColors.credit : AppColors.debit;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.description,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    Text(DateFormat('d MMM yyyy, h:mm a').format(entry.date),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    if (entry.attachmentName != null) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.attach_file_rounded, size: 12, color: AppColors.textSecondary),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isCredit ? '+' : '-'} ${currency.format(entry.amount)}',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: color),
              ),
              Text('Bal: ${currency.format(entry.runningBalance)}',
                  style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}