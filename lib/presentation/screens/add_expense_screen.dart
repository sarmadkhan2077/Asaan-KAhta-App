import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../providers/auth_provider.dart';
import '../providers/bank_provider.dart';
import '../../feature/expense/expense_models.dart';
import '../providers/expense_provider.dart';

/// FR-EXP-001 – Record Expense
/// FR-EXP-002 – Categories (+ custom)
/// FR-EXP-006 – Recurring Expenses
/// FR-EXP-007 – Attachments (stub)
class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _vendorController = TextEditingController();
  final _notesController = TextEditingController();
  final _customCategoryController = TextEditingController();

  String? _category;
  ExpensePaymentMethod _paymentMethod = ExpensePaymentMethod.cash;
  String? _bankAccountId;
  DateTime _date = DateTime.now();
  bool _isRecurring = false;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  bool _requiresApproval = false;
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a category'), backgroundColor: AppColors.error));
      return;
    }
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    await ref.read(expenseProvider.notifier).recordExpense(
      title: _titleController.text.trim(), category: _category!, amount: double.parse(_amountController.text),
      paymentMethod: _paymentMethod, date: _date, vendor: _vendorController.text.trim().isEmpty ? null : _vendorController.text.trim(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      requiresApproval: _requiresApproval, isRecurring: _isRecurring, recurringFrequency: _isRecurring ? _frequency : null,
      createdBy: userName, bankAccountId: _bankAccountId,
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_requiresApproval ? 'Expense submitted for approval' : 'Expense recorded')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(expenseProvider).categories;
    final bankAccounts = ref.watch(bankProvider).accounts;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(label: 'Expense Title', controller: _titleController, prefixIcon: Icons.title_rounded, validator: (v) => Validators.required(v, field: 'Title')),
                const SizedBox(height: 14),
                CustomTextField(label: 'Amount', controller: _amountController, prefixIcon: Icons.attach_money_rounded, keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Amount')),
                const SizedBox(height: 16),

                const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    ...categories.map((c) => ChoiceChip(label: Text(c, style: const TextStyle(fontSize: 12)), selected: _category == c, onSelected: (_) => setState(() => _category = c))),
                    ActionChip(avatar: const Icon(Icons.add, size: 14), label: const Text('Custom', style: TextStyle(fontSize: 12)), onPressed: _showAddCategoryDialog),
                  ],
                ),
                const SizedBox(height: 16),

                const Text('Payment Method', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: ExpensePaymentMethod.values.map((m) => ChoiceChip(label: Text(m.label, style: const TextStyle(fontSize: 12)), selected: _paymentMethod == m, onSelected: (_) => setState(() => _paymentMethod = m))).toList(),
                ),
                if (_paymentMethod != ExpensePaymentMethod.cash) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _bankAccountId,
                    decoration: InputDecoration(labelText: 'Pay From', prefixIcon: const Icon(Icons.account_balance_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    items: bankAccounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.bankName} · ${a.maskedAccountNumber}', style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (v) => setState(() => _bankAccountId = v),
                  ),
                ],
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

                CustomTextField(label: 'Vendor/Supplier (Optional)', controller: _vendorController, prefixIcon: Icons.storefront_outlined),
                const SizedBox(height: 14),
                CustomTextField(label: 'Notes (Optional)', controller: _notesController, prefixIcon: Icons.note_alt_outlined, maxLines: 3),
                const SizedBox(height: 14),

                SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Recurring Expense', style: TextStyle(fontSize: 13.5)), value: _isRecurring, onChanged: (v) => setState(() => _isRecurring = v)),
                if (_isRecurring) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: RecurringFrequency.values.map((f) => ChoiceChip(label: Text(f.label, style: const TextStyle(fontSize: 12)), selected: _frequency == f, onSelected: (_) => setState(() => _frequency = f))).toList(),
                  ),
                ],
                const SizedBox(height: 8),

                SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Requires Approval', style: TextStyle(fontSize: 13.5)), subtitle: const Text('Owner/Manager must approve before it affects books', style: TextStyle(fontSize: 11)), value: _requiresApproval, onChanged: (v) => setState(() => _requiresApproval = v)),
                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attachment picker goes here (file_picker + image_picker, PDF/JPG/PNG max 10MB)'))),
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Attach Receipt (Optional)'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 28),

                CustomButton(label: _requiresApproval ? 'Submit for Approval' : 'Save Expense', color: AppColors.debit, isLoading: _isSaving, onPressed: _handleSave),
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
        content: TextField(controller: _customCategoryController, decoration: const InputDecoration(hintText: 'Category name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (_customCategoryController.text.trim().isNotEmpty) {
                ref.read(expenseProvider.notifier).addCategory(_customCategoryController.text.trim());
                setState(() => _category = _customCategoryController.text.trim());
                _customCategoryController.clear();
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