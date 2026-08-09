import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../../feature/cashbook/cash_models.dart';
import '../providers/cash_provider.dart';

/// FR-CASH-005 – Edit Cash Transaction (blocked if locked by closing)
/// FR-CASH-006 – Delete Cash Transaction (with confirmation)
class CashTransactionDetailScreen extends ConsumerStatefulWidget {
  final String transactionId;
  const CashTransactionDetailScreen({super.key, required this.transactionId});

  @override
  ConsumerState<CashTransactionDetailScreen> createState() => _CashTransactionDetailScreenState();
}

class _CashTransactionDetailScreenState extends ConsumerState<CashTransactionDetailScreen> {
  bool _isEditing = false;
  late TextEditingController _amountController;
  late TextEditingController _descriptionController;

  @override
  Widget build(BuildContext context) {
    final txn = ref.watch(cashProvider).transactions.firstWhere((t) => t.id == widget.transactionId);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(txn.id),
        actions: [
          if (!txn.isLocked)
            IconButton(
              icon: Icon(_isEditing ? Icons.close_rounded : Icons.edit_outlined),
              onPressed: () => setState(() {
                _isEditing = !_isEditing;
                if (_isEditing) {
                  _amountController = TextEditingController(text: txn.amount.toStringAsFixed(0));
                  _descriptionController = TextEditingController(text: txn.description);
                }
              }),
            ),
          if (!txn.isLocked)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              onPressed: () => _confirmDelete(context, txn),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _isEditing ? _buildEditForm(txn) : _buildDetail(txn, currency),
        ),
      ),
    );
  }

  Widget _buildDetail(CashTransaction txn, NumberFormat currency) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (txn.isLocked)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: AppColors.textSecondary.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textSecondary),
                SizedBox(width: 8),
                Expanded(child: Text('Locked — part of a Daily Closing. Reopen the day to edit.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary))),
              ],
            ),
          ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(txn.category, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(txn.type.label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              Text('${txn.type.isInflow ? '+' : '-'} ${currency.format(txn.amount)}',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: txn.type.isInflow ? AppColors.credit : AppColors.debit)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _row('Description', txn.description),
        _row('Date', DateFormat('d MMM yyyy, h:mm a').format(txn.date)),
        if (txn.partyName != null) _row('Party', txn.partyName!),
        _row('Opening Balance', currency.format(txn.openingBalance)),
        _row('Closing Balance', currency.format(txn.closingBalance)),
        if (txn.reason != null) _row('Reason', txn.reason!),
        if (txn.notes != null && txn.notes!.isNotEmpty) _row('Notes', txn.notes!),
        _row('Created By', txn.createdBy),
        if (txn.editHistory.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Edit History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          ...txn.editHistory.map((h) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text(h, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          )),
        ],
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildEditForm(CashTransaction txn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Editing this transaction will recalculate the entire Cash Book balance chain.',
            style: TextStyle(fontSize: 12, color: AppColors.warning)),
        const SizedBox(height: 16),
        CustomTextField(label: 'Amount', controller: _amountController, keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Amount')),
        const SizedBox(height: 14),
        CustomTextField(label: 'Description', controller: _descriptionController, validator: (v) => Validators.required(v, field: 'Description')),
        const SizedBox(height: 24),
        CustomButton(
          label: 'Save Changes',
          onPressed: () async {
            final userName = ref.read(authProvider).userName ?? 'You';
            final success = await ref.read(cashProvider.notifier).editTransaction(
              txn.id, amount: double.tryParse(_amountController.text), description: _descriptionController.text.trim(), editedBy: userName,
            );
            if (mounted) {
              setState(() => _isEditing = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(success ? 'Transaction updated — balances recalculated' : 'Cannot edit a locked transaction')),
              );
            }
          },
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, CashTransaction txn) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Transaction?'),
        content: Text('This will delete ${txn.id} and recalculate all later balances. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final userName = ref.read(authProvider).userName ?? 'You';
              await ref.read(cashProvider.notifier).deleteTransaction(txn.id, deletedBy: userName);
              if (mounted) {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              }
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}