import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../providers/bank_provider.dart';

/// FR-BANK-005 – Record Deposit
/// FR-BANK-006 – Record Withdrawal (blocked if insufficient balance)
/// FR-BANK-013 – optional Cheque fields
/// FR-BANK-017 – attachment stub
class AddBankTransactionScreen extends ConsumerStatefulWidget {
  final String accountId;
  final bool isDeposit;
  const AddBankTransactionScreen({super.key, required this.accountId, required this.isDeposit});

  @override
  ConsumerState<AddBankTransactionScreen> createState() => _AddBankTransactionScreenState();
}

class _AddBankTransactionScreenState extends ConsumerState<AddBankTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _chequeNumberController = TextEditingController();
  DateTime _date = DateTime.now();
  DateTime? _chequeDueDate;
  bool _isCheque = false;
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    final notifier = ref.read(bankProvider.notifier);
    final amount = double.parse(_amountController.text);

    if (_isCheque) {
      await notifier.recordCheque(
        accountId: widget.accountId,
        isIncoming: widget.isDeposit,
        amount: amount,
        chequeNumber: _chequeNumberController.text.trim(),
        issueDate: _date,
        dueDate: _chequeDueDate ?? _date,
        description: _descriptionController.text.trim(),
        createdBy: userName,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cheque recorded')));
      }
      return;
    }

    if (widget.isDeposit) {
      await notifier.recordDeposit(
        accountId: widget.accountId, category: 'Deposit', amount: amount, date: _date,
        description: _descriptionController.text.trim(), notes: _notesController.text.trim(), createdBy: userName,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deposit recorded')));
      }
    } else {
      final success = await notifier.recordWithdrawal(
        accountId: widget.accountId, amount: amount, date: _date,
        description: _descriptionController.text.trim(), notes: _notesController.text.trim(), createdBy: userName,
      );
      if (mounted) {
        if (success) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal recorded')));
        } else {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Insufficient balance for this withdrawal'), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isDeposit ? 'Record Deposit' : 'Record Withdrawal')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  label: 'Amount', controller: _amountController, prefixIcon: Icons.attach_money_rounded,
                  keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Description', controller: _descriptionController, prefixIcon: Icons.description_outlined,
                  validator: (v) => Validators.required(v, field: 'Description'),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 30)));
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: 'Date', prefixIcon: const Icon(Icons.calendar_today_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text('${_date.day}/${_date.month}/${_date.year}'),
                  ),
                ),
                const SizedBox(height: 14),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('This is a cheque transaction', style: TextStyle(fontSize: 13.5)),
                  value: _isCheque,
                  onChanged: (v) => setState(() => _isCheque = v),
                ),
                if (_isCheque) ...[
                  const SizedBox(height: 8),
                  CustomTextField(
                    label: 'Cheque Number', controller: _chequeNumberController, prefixIcon: Icons.numbers_rounded,
                    validator: (v) => _isCheque ? Validators.required(v, field: 'Cheque number') : null,
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 180)));
                      if (picked != null) setState(() => _chequeDueDate = picked);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: 'Cheque Due Date', prefixIcon: const Icon(Icons.event_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text(_chequeDueDate == null ? 'Select date' : '${_chequeDueDate!.day}/${_chequeDueDate!.month}/${_chequeDueDate!.year}'),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                CustomTextField(label: 'Notes (Optional)', controller: _notesController, prefixIcon: Icons.note_alt_outlined, maxLines: 3),
                const SizedBox(height: 14),

                OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Attachment picker goes here (deposit slips, receipts, cheque images)')),
                  ),
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Attach Document (Optional)'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 28),

                CustomButton(
                  label: 'Save Transaction',
                  color: widget.isDeposit ? AppColors.credit : AppColors.debit,
                  isLoading: _isSaving,
                  onPressed: _handleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}