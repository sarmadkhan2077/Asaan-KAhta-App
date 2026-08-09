import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../providers/cash_provider.dart';

/// FR-CASH-010 – Cash Reconciliation: compares the system's expected
/// balance against a physically counted amount, and — if they differ —
/// requires a reason before saving an adjustment entry.
class CashReconciliationScreen extends ConsumerStatefulWidget {
  const CashReconciliationScreen({super.key});

  @override
  ConsumerState<CashReconciliationScreen> createState() => _CashReconciliationScreenState();
}

class _CashReconciliationScreenState extends ConsumerState<CashReconciliationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _countController = TextEditingController();
  final _reasonController = TextEditingController();
  double? _variance;
  bool _isSaving = false;

  void _calculateVariance(double expected) {
    final count = double.tryParse(_countController.text);
    setState(() => _variance = count == null ? null : count - expected);
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_variance != null && _variance != 0 && _reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a reason for the variance'), backgroundColor: AppColors.error),
      );
      return;
    }
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    await ref.read(cashProvider.notifier).reconcile(
      physicalCount: double.parse(_countController.text),
      reason: _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim(),
      userName: userName,
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reconciliation recorded')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final expected = ref.watch(cashProvider).currentBalance;
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: const AppBar(title: Text('Cash Reconciliation')),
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
                      const Text('Expected Cash Balance', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text(currency.format(expected), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'Physical Cash Count',
                  controller: _countController,
                  prefixIcon: Icons.calculate_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveNumber(v, field: 'Physical count'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => _calculateVariance(expected),
                  child: const Text('Calculate Variance'),
                ),
                if (_variance != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (_variance == 0 ? AppColors.success : AppColors.error).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(_variance == 0 ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                            color: _variance == 0 ? AppColors.success : AppColors.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _variance == 0
                                ? 'No variance — cash matches records'
                                : 'Variance: ${_variance! > 0 ? '+' : ''}${currency.format(_variance!)}',
                            style: TextStyle(fontWeight: FontWeight.w600, color: _variance == 0 ? AppColors.success : AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_variance != null && _variance != 0) ...[
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Reason for Variance',
                    controller: _reasonController,
                    prefixIcon: Icons.info_outline,
                    maxLines: 2,
                    validator: (v) => Validators.required(v, field: 'Reason'),
                  ),
                ],
                const SizedBox(height: 28),
                CustomButton(label: 'Save Reconciliation', isLoading: _isSaving, onPressed: _handleSave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}