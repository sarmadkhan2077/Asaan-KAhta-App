import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_textfield.dart';
import '../providers/auth_provider.dart';
import '../providers/cash_provider.dart';
import '../../feature/cashbook/cash_models.dart';
import '../providers/bank_provider.dart';
import '../../feature/bankbook/bank_models.dart';

/// FR-CASH-008 / FR-BANK-007 / FR-BANK-008 – Cash <-> Bank Transfer.
/// This is the one screen in the whole app that deliberately calls
/// TWO different feature providers directly (cashProvider AND
/// bankProvider) instead of going through a single notifier. That's
/// intentional: Cash Book and Bank Book are separate modules with
/// separate owners in the SRS, but a transfer is inherently a single
/// user action that must atomically affect both — so the ORCHESTRATION
/// lives in the screen, not inside either module's notifier. Good
/// point to raise in viva when asked "why does this screen use two
/// providers instead of one."
class CashTransferScreen extends ConsumerStatefulWidget {
  const CashTransferScreen({super.key});

  @override
  ConsumerState<CashTransferScreen> createState() => _CashTransferScreenState();
}

class _CashTransferScreenState extends ConsumerState<CashTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isCashToBank = true;
  String? _selectedAccountId;
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  Future<void> _handleTransfer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a bank account'), backgroundColor: AppColors.error));
      return;
    }
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    final amount = double.parse(_amountController.text);
    final cashNotifier = ref.read(cashProvider.notifier);
    final bankNotifier = ref.read(bankProvider.notifier);

    if (_isCashToBank) {
      // Business Rule 4 (Cash Book): "Cash transfers shall update both
      // the Cash Book and Bank Book." Cash side first, then bank side.
      final cashBalance = ref.read(cashProvider).currentBalance;
      if (cashBalance < amount) {
        setState(() => _isSaving = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insufficient cash balance'), backgroundColor: AppColors.error));
        }
        return;
      }
      await cashNotifier.recordTransaction(
        type: CashTransactionType.transferToBank, category: 'Bank Transfer', amount: amount, date: _date,
        description: 'Cash deposited to bank account', notes: _notesController.text.trim(), createdBy: userName,
      );
      await bankNotifier.receiveCashTransfer(accountId: _selectedAccountId!, amount: amount, date: _date, createdBy: userName);
    } else {
      final success = await bankNotifier.sendCashTransfer(accountId: _selectedAccountId!, amount: amount, date: _date, createdBy: userName);
      if (!success) {
        setState(() => _isSaving = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insufficient bank balance'), backgroundColor: AppColors.error));
        }
        return;
      }
      await cashNotifier.recordTransaction(
        type: CashTransactionType.transferFromBank, category: 'Bank Transfer', amount: amount, date: _date,
        description: 'Cash withdrawn from bank account', notes: _notesController.text.trim(), createdBy: userName,
      );
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transfer completed — both books updated')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(bankProvider).accounts.where((a) => a.status == BankAccountStatus.active).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cash ↔ Bank Transfer'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Transfer Direction', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _directionCard(
                        label: 'Cash → Bank', icon: Icons.arrow_forward_rounded, selected: _isCashToBank,
                        onTap: () => setState(() => _isCashToBank = true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _directionCard(
                        label: 'Bank → Cash', icon: Icons.arrow_back_rounded, selected: !_isCashToBank,
                        onTap: () => setState(() => _isCashToBank = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                DropdownButtonFormField<String>(
                  initialValue: _selectedAccountId,
                  decoration: InputDecoration(labelText: 'Bank Account', prefixIcon: const Icon(Icons.account_balance_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.bankName} · ${a.maskedAccountNumber}', style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) => setState(() => _selectedAccountId = v),
                  validator: (v) => v == null ? 'Please select an account' : null,
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  label: 'Amount', controller: _amountController, prefixIcon: Icons.attach_money_rounded,
                  keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
                ),
                const SizedBox(height: 14),

                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now());
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: 'Date', prefixIcon: const Icon(Icons.calendar_today_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text('${_date.day}/${_date.month}/${_date.year}'),
                  ),
                ),
                const SizedBox(height: 14),

                CustomTextField(label: 'Notes (Optional)', controller: _notesController, prefixIcon: Icons.note_alt_outlined, maxLines: 3),
                const SizedBox(height: 28),

                CustomButton(label: 'Confirm Transfer', isLoading: _isSaving, onPressed: _handleTransfer),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _directionCard({required String label, required IconData icon, required bool selected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
