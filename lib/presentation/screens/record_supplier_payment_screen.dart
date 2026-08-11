import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/supplier/supplier_model.dart';
import '../providers/supplier_provider.dart';

/// FR-SUP-009 – Record Supplier Payment.
/// Input: Supplier (pre-selected), Amount, Payment Method, Date, Notes,
/// Attachment. On save: updates Supplier Ledger, Cash Book/Bank Book,
/// Dashboard. Same structure as RecordCustomerPaymentScreen — kept as
/// a separate file (not a shared generic widget) because the SRS
/// treats Customer and Supplier as two distinct modules with their own
/// permissions (Cashier can record customer payments; here Cashier
/// only has View access per FR-SUP-003 actors table).
class RecordSupplierPaymentScreen extends ConsumerStatefulWidget {
  final Supplier supplier;
  const RecordSupplierPaymentScreen({super.key, required this.supplier});

  @override
  ConsumerState<RecordSupplierPaymentScreen> createState() => _RecordSupplierPaymentScreenState();
}

class _RecordSupplierPaymentScreenState extends ConsumerState<RecordSupplierPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _method = 'Bank Transfer';
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    await ref.read(supplierProvider.notifier).recordPayment(
      supplierId: widget.supplier.id,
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
                      const Icon(Icons.local_shipping_outlined, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Text(widget.supplier.name, style: const TextStyle(fontWeight: FontWeight.bold)),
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