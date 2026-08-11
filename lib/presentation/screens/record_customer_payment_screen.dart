import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/customer/domain/customer_models.dart';
import '../providers/customer_provider.dart';

/// FR-CUST-009 – Record Customer Payment.
/// Input: Customer (pre-selected here), Amount, Payment Method, Date,
/// Notes, Attachment. On save, updates Customer Ledger, Cash Book, and
/// Dashboard — this screen only performs the Customer Ledger update
/// directly; Cash Book/Dashboard sync is the seam noted in the provider.
class RecordCustomerPaymentScreen extends ConsumerStatefulWidget {
  final Customer customer;
  const RecordCustomerPaymentScreen({super.key, required this.customer});

  @override
  ConsumerState<RecordCustomerPaymentScreen> createState() => _RecordCustomerPaymentScreenState();
}

class _RecordCustomerPaymentScreenState extends ConsumerState<RecordCustomerPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _method = 'Cash';
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    await ref.read(customerProvider.notifier).recordPayment(
      customerId: widget.customer.id,
      amount: double.parse(_amountController.text),
      method: _method,
      notes: _notesController.text.trim(),
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment recorded successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Payment')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Text(widget.customer.name,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                CustomTextField(
                  label: 'Amount',
                  controller: _amountController,
                  prefixIcon: Icons.attach_money_rounded,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
                ),
                const SizedBox(height: 14),

                const Text('Payment Method', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Cash', 'Bank Transfer', 'Cheque', 'Online'].map((m) {
                    return ChoiceChip(
                      label: Text(m, style: const TextStyle(fontSize: 12)),
                      selected: _method == m,
                      onSelected: (_) => setState(() => _method = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Date',
                      prefixIcon: const Icon(Icons.calendar_today_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('${_date.day}/${_date.month}/${_date.year}'),
                  ),
                ),
                const SizedBox(height: 14),

                CustomTextField(
                  label: 'Notes (Optional)',
                  controller: _notesController,
                  prefixIcon: Icons.note_alt_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 14),

                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Attachment picker goes here (file_picker package)')),
                    );
                  },
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Attach Receipt (Optional)'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 28),

                CustomButton(
                  label: 'Save Payment',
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