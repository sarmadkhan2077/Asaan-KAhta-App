import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/kahta/domain/khata_models.dart';

/// FR-LEDGER-003 – one row of the unified Khata list: shows Transaction
/// ID, party (with a Customer/Supplier badge), description, amount
/// with direction color, and running balance for that party.
class KhataEntryTile extends StatelessWidget {
  final KhataEntry entry;
  final VoidCallback onTap;

  const KhataEntryTile({super.key, required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final isIncrease = entry.type.increasesBalance;
    final color = isIncrease ? AppColors.debit : AppColors.credit;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(_iconFor(entry.type), size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(entry.partyName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                            overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: entry.partyType == PartyType.customer
                              ? AppColors.primaryLight
                              : AppColors.secondary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(entry.partyType.label,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: entry.partyType == PartyType.customer ? AppColors.primary : AppColors.secondary,
                            )),
                      ),
                      if (!entry.isSynced) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.cloud_off_rounded, size: 12, color: AppColors.warning),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${entry.id} · ${entry.type.label}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  Text(DateFormat('d MMM yyyy').format(entry.date),
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncrease ? '+' : '-'} ${currency.format(entry.amount)}',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: color),
                ),
                Text('Bal: ${currency.format(entry.closingBalance)}',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(KhataTransactionType type) {
    switch (type) {
      case KhataTransactionType.credit:
        return Icons.trending_up_rounded;
      case KhataTransactionType.debit:
        return Icons.trending_down_rounded;
      case KhataTransactionType.paymentReceived:
        return Icons.call_received_rounded;
      case KhataTransactionType.paymentMade:
        return Icons.call_made_rounded;
      case KhataTransactionType.adjustment:
        return Icons.tune_rounded;
      case KhataTransactionType.discount:
        return Icons.percent_rounded;
      case KhataTransactionType.returnItem:
        return Icons.keyboard_return_rounded;
    }
  }
}
