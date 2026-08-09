import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/purchase_models.dart';
import '../providers/purchase_provider.dart';

/// FR-PUR-004 (view) + FR-PUR-014 (Return) + FR-PUR-015 (Cancel)
class PurchaseInvoiceDetailScreen extends ConsumerWidget {
  final String invoiceId;
  const PurchaseInvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoice = ref.watch(purchaseProvider).invoices.firstWhere((i) => i.id == invoiceId);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(invoice.id),
        actions: [
          IconButton(icon: const Icon(Icons.share_outlined), onPressed: () => _showShareOptions(context)),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(invoice.supplierName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(DateFormat('d MMM yyyy, h:mm a').format(invoice.date), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  StatusBadge(status: invoice.status.label),
                ],
              ),
              const SizedBox(height: 20),

              const Text('Items Received', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              ...invoice.items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(child: Text('${item.productName} × ${item.quantity}', style: const TextStyle(fontSize: 13))),
                    Text(currency.format(item.lineTotal), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              )),
              const Divider(height: 24),

              _row('Subtotal', currency.format(invoice.subtotal)),
              _row('Tax (${invoice.taxPercent}%)', '+ ${currency.format(invoice.taxAmount)}'),
              _row('Grand Total', currency.format(invoice.grandTotal), bold: true),
              const SizedBox(height: 8),
              _row('Payment Method', invoice.paymentMethod.label),
              _row('Amount Paid', currency.format(invoice.paidAmount)),
              if (invoice.remainingBalance > 0) _row('Outstanding to Supplier', currency.format(invoice.remainingBalance), color: AppColors.debit),
              _row('Recorded By', invoice.createdBy),
              if (invoice.cancelReason != null) _row('Reason', invoice.cancelReason!),

              if (invoice.status == PurchaseInvoiceStatus.completed) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        label: 'Process Return', icon: Icons.keyboard_return_rounded, isOutlined: true,
                        onPressed: () => _showReasonDialog(context, ref, isReturn: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        label: 'Cancel Invoice', icon: Icons.cancel_outlined, color: AppColors.error,
                        onPressed: () => _showReasonDialog(context, ref, isReturn: false),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 14 : 12.5, color: AppColors.textSecondary, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: bold ? 15 : 13, fontWeight: FontWeight.bold, color: color ?? (bold ? AppColors.secondary : AppColors.textPrimary))),
        ],
      ),
    );
  }

  void _showReasonDialog(BuildContext context, WidgetRef ref, {required bool isReturn}) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isReturn ? 'Process Return' : 'Cancel Invoice'),
        content: TextField(controller: reasonController, decoration: const InputDecoration(hintText: 'Reason'), maxLines: 2),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Back')),
          TextButton(
            onPressed: () async {
              final userName = ref.read(authProvider).userName ?? 'You';
              if (isReturn) {
                await ref.read(purchaseProvider.notifier).processReturn(invoiceId, reason: reasonController.text.trim(), processedBy: userName);
              } else {
                await ref.read(purchaseProvider.notifier).cancelInvoice(invoiceId, reason: reasonController.text.trim(), cancelledBy: userName);
              }
              if (context.mounted) Navigator.pop(dialogContext);
            },
            child: Text(isReturn ? 'Confirm Return' : 'Confirm Cancel', style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _showShareOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.print_outlined), title: const Text('Print'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('Download PDF'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.email_outlined), title: const Text('Email to Supplier'), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}