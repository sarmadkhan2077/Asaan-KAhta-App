import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../providers/bank_provider.dart';

/// FR-BANK-016 – Bank Reconciliation: compares the system balance
/// against the bank statement balance. Business Rule 6: reconciliation
/// never alters the original transactions — it only records the
/// comparison and any variance, same principle as Cash Reconciliation.
class BankReconciliationScreen extends ConsumerStatefulWidget {
  final String accountId;
  const BankReconciliationScreen({super.key, required this.accountId});

  @override
  ConsumerState<BankReconciliationScreen> createState() => _BankReconciliationScreenState();
}

class _BankReconciliationScreenState extends ConsumerState<BankReconciliationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _statementBalanceController = TextEditingController();
  double? _variance;
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    final variance = await ref.read(bankProvider.notifier).reconcile(
      accountId: widget.accountId,
      statementBalance: double.parse(_statementBalanceController.text),
      userName: userName,
    );
    setState(() => _variance = variance);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reconciliation saved')));
    }
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(bankProvider).accounts.firstWhere((a) => a.id == widget.accountId);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Bank Reconciliation')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${account.bankName} · ${account.maskedAccountNumber}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      const Text('System Balance', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text(currency.format(account.currentBalance), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'Bank Statement Balance',
                  controller: _statementBalanceController,
                  prefixIcon: Icons.account_balance_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveNumber(v, field: 'Statement balance'),
                ),
                if (_variance != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: (_variance == 0 ? AppColors.success : AppColors.error).withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        Icon(_variance == 0 ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: _variance == 0 ? AppColors.success : AppColors.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _variance == 0 ? 'Balances match — no discrepancy' : 'Discrepancy: ${_variance! > 0 ? '+' : ''}${currency.format(_variance!)}',
                            style: TextStyle(fontWeight: FontWeight.w600, color: _variance == 0 ? AppColors.success : AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                CustomButton(label: 'Compare & Save', isLoading: _isSaving, onPressed: _handleSave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}