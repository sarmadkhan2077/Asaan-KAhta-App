import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/bankbook/bank_models.dart';
import '../providers/bank_provider.dart';

/// FR-BANK-001 (Add) + FR-BANK-002 (Edit). Opening Balance is only
/// editable before any transactions exist, per FR-BANK-002 — enforced
/// here by simply not showing that field once editing an account.
class AddEditBankAccountScreen extends ConsumerStatefulWidget {
  final BankAccount? existing;
  const AddEditBankAccountScreen({super.key, this.existing});

  @override
  ConsumerState<AddEditBankAccountScreen> createState() => _AddEditBankAccountScreenState();
}

class _AddEditBankAccountScreenState extends ConsumerState<AddEditBankAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _accountName;
  late final TextEditingController _accountNumber;
  late final TextEditingController _iban;
  late final TextEditingController _branchName;
  late final TextEditingController _branchCode;
  late final TextEditingController _openingBalance;
  String _bankName = kBankNames.first;
  String _currency = 'PKR';
  bool _isSaving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _accountName = TextEditingController(text: a?.accountName);
    _accountNumber = TextEditingController(text: a?.accountNumber);
    _iban = TextEditingController(text: a?.iban);
    _branchName = TextEditingController(text: a?.branchName);
    _branchCode = TextEditingController(text: a?.branchCode);
    _openingBalance = TextEditingController(text: a?.openingBalance.toStringAsFixed(0) ?? '0');
    if (a != null) {
      _bankName = a.bankName;
      _currency = a.currency;
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final notifier = ref.read(bankProvider.notifier);
    if (_isEdit) {
      final updated = widget.existing!.copyWith(
        bankName: _bankName,
        accountName: _accountName.text.trim(),
        branchName: _branchName.text.trim(),
      );
      await notifier.updateAccount(updated);
    } else {
      await notifier.addAccount(BankAccount(
        id: '', bankName: _bankName, accountName: _accountName.text.trim(),
        accountNumber: _accountNumber.text.trim(), iban: _iban.text.trim().isEmpty ? null : _iban.text.trim(),
        branchName: _branchName.text.trim(), branchCode: _branchCode.text.trim().isEmpty ? null : _branchCode.text.trim(),
        currency: _currency, openingBalance: double.tryParse(_openingBalance.text) ?? 0,
        currentBalance: 0, createdDate: DateTime.now(),
      ));
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isEdit ? 'Account updated' : 'Bank account added')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Bank Account' : 'Add Bank Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bank', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: kBankNames.map((b) => ChoiceChip(
                    label: Text(b, style: const TextStyle(fontSize: 12)),
                    selected: _bankName == b,
                    onSelected: (_) => setState(() => _bankName = b),
                  )).toList(),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Account Name',
                  controller: _accountName,
                  prefixIcon: Icons.badge_outlined,
                  validator: (v) => Validators.required(v, field: 'Account name'),
                ),
                const SizedBox(height: 14),
                if (!_isEdit)
                  CustomTextField(
                    label: 'Account Number',
                    controller: _accountNumber,
                    prefixIcon: Icons.numbers_rounded,
                    keyboardType: TextInputType.number,
                    validator: (v) => Validators.required(v, field: 'Account number'),
                  ),
                if (!_isEdit) const SizedBox(height: 14),
                CustomTextField(label: 'IBAN (Optional)', controller: _iban, prefixIcon: Icons.credit_card_outlined),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Branch Name',
                  controller: _branchName,
                  prefixIcon: Icons.location_on_outlined,
                  validator: (v) => Validators.required(v, field: 'Branch name'),
                ),
                const SizedBox(height: 14),
                CustomTextField(label: 'Branch Code (Optional)', controller: _branchCode, prefixIcon: Icons.tag_outlined),
                const SizedBox(height: 14),
                if (!_isEdit) ...[
                  DropdownButtonFormField<String>(
                    value: _currency,
                    decoration: InputDecoration(labelText: 'Currency', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    items: const ['PKR', 'USD', 'EUR', 'GBP', 'AED'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setState(() => _currency = v!),
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    label: 'Opening Balance',
                    controller: _openingBalance,
                    prefixIcon: Icons.account_balance_wallet_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 14),
                CustomButton(label: _isEdit ? 'Save Changes' : 'Add Account', isLoading: _isSaving, onPressed: _handleSave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}