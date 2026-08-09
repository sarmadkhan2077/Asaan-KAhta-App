import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../../feature/cashbook/cash_models.dart';
import '../providers/cash_provider.dart';

/// FR-CASH-001 – Record Cash Income
/// FR-CASH-002 – Record Cash Expense
/// FR-CASH-007 – category picker (predefined + "add custom")
class AddCashTransactionScreen extends ConsumerStatefulWidget {
  final bool isIncome;
  const AddCashTransactionScreen({super.key, required this.isIncome});

  @override
  ConsumerState<AddCashTransactionScreen> createState() => _AddCashTransactionScreenState();
}

class _AddCashTransactionScreenState extends ConsumerState<AddCashTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _partyController = TextEditingController();
  final _notesController = TextEditingController();
  final _customCategoryController = TextEditingController();

  late List<String> _categories;
  String? _selectedCategory;
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _categories = widget.isIncome ? [...kCashIncomeCategories] : [...kCashExpenseCategories];
    _selectedCategory = _categories.first;
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    final withinLimits = await ref.read(cashProvider.notifier).recordTransaction(
      type: widget.isIncome ? CashTransactionType.income : CashTransactionType.expense,
      category: _selectedCategory!,
      amount: double.parse(_amountController.text),
      date: _date,
      description: _descriptionController.text.trim(),
      partyName: _partyController.text.trim().isEmpty ? null : _partyController.text.trim(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      createdBy: userName,
    );

    if (mounted) {
      Navigator.pop(context);
      if (!withinLimits) {
        // FR-CASH-023 – notify if balance crosses configured limits
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Cash balance is outside the configured min/max limit'), backgroundColor: AppColors.warning),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaction recorded')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.isIncome ? 'Record Cash Income' : 'Record Cash Expense')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  label: 'Amount',
                  controller: _amountController,
                  prefixIcon: Icons.attach_money_rounded,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
                ),
                const SizedBox(height: 16),

                Text('${widget.isIncome ? 'Income' : 'Expense'} Category', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    ..._categories.map((cat) => ChoiceChip(
                      label: Text(cat, style: const TextStyle(fontSize: 12)),
                      selected: _selectedCategory == cat,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    )),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 14),
                      label: const Text('Custom', style: TextStyle(fontSize: 12)),
                      onPressed: () => _showAddCategoryDialog(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  label: 'Description',
                  controller: _descriptionController,
                  prefixIcon: Icons.description_outlined,
                  validator: (v) => Validators.required(v, field: 'Description'),
                ),
                const SizedBox(height: 14),

                CustomTextField(
                  label: widget.isIncome ? 'Customer (Optional)' : 'Paid To (Optional)',
                  controller: _partyController,
                  prefixIcon: Icons.person_outline,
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
                const SizedBox(height: 14),

                OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Attachment picker goes here (file_picker, max 10MB — receipts/bills/invoices)')),
                  ),
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Attach Receipt (Optional)'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 28),

                CustomButton(
                  label: 'Save Transaction',
                  color: widget.isIncome ? AppColors.credit : AppColors.debit,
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

  void _showAddCategoryDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Custom Category'),
        content: TextField(
          controller: _customCategoryController,
          decoration: const InputDecoration(hintText: 'Category name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (_customCategoryController.text.trim().isNotEmpty) {
                setState(() {
                  _categories.add(_customCategoryController.text.trim());
                  _selectedCategory = _customCategoryController.text.trim();
                  _customCategoryController.clear();
                });
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}