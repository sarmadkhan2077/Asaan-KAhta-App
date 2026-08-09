import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../providers/auth_provider.dart';
import '../providers/customer_provider.dart';
import '../providers/supplier_provider.dart';
import '../../feature/kahta/domain/khata_models.dart';
import '../providers/khata_provider.dart';

/// FR-LEDGER-001 – Create Ledger Entry.
/// Party list is pulled live from the Customer and Supplier modules
/// (ref.watch on their providers) so this form never goes out of sync
/// with the parties that actually exist — a good example of one
/// module (Khata) depending on two others (Customer, Supplier)
/// through Riverpod rather than duplicating party data.
class AddLedgerEntryScreen extends ConsumerStatefulWidget {
  const AddLedgerEntryScreen({super.key});

  @override
  ConsumerState<AddLedgerEntryScreen> createState() => _AddLedgerEntryScreenState();
}

class _AddLedgerEntryScreenState extends ConsumerState<AddLedgerEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  final _reasonController = TextEditingController();

  PartyType _partyType = PartyType.customer;
  String? _selectedPartyId;
  String? _selectedPartyName;
  KhataTransactionType _type = KhataTransactionType.credit;
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPartyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer or supplier'), backgroundColor: AppColors.error),
      );
      return;
    }
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    await ref.read(khataProvider.notifier).addEntry(
      partyId: _selectedPartyId!,
      partyName: _selectedPartyName!,
      partyType: _partyType,
      type: _type,
      amount: double.parse(_amountController.text),
      date: _date,
      description: _descriptionController.text.trim(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      reason: _type.requiresReason ? _reasonController.text.trim() : null,
      createdBy: userName,
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ledger entry created')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider).customers;
    final suppliers = ref.watch(supplierProvider).suppliers;
    final partyOptions = _partyType == PartyType.customer
        ? customers.map((c) => (c.id, c.name)).toList()
        : suppliers.map((s) => (s.id, s.name)).toList();

    return Scaffold(
      appBar:  AppBar(title: Text('New Ledger Entry')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Party Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Customer'),
                        selected: _partyType == PartyType.customer,
                        onSelected: (_) => setState(() {
                          _partyType = PartyType.customer;
                          _selectedPartyId = null;
                          _selectedPartyName = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Supplier'),
                        selected: _partyType == PartyType.supplier,
                        onSelected: (_) => setState(() {
                          _partyType = PartyType.supplier;
                          _selectedPartyId = null;
                          _selectedPartyName = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _selectedPartyId,
                  decoration: InputDecoration(
                    labelText: _partyType == PartyType.customer ? 'Select Customer' : 'Select Supplier',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: partyOptions
                      .map((p) => DropdownMenuItem(value: p.$1, child: Text(p.$2, style: const TextStyle(fontSize: 13))))
                      .toList(),
                  onChanged: (id) {
                    final match = partyOptions.firstWhere((p) => p.$1 == id);
                    setState(() {
                      _selectedPartyId = match.$1;
                      _selectedPartyName = match.$2;
                    });
                  },
                  validator: (v) => v == null ? 'Please select a party' : null,
                ),
                const SizedBox(height: 20),

                const Text('Transaction Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)), // FR-LEDGER-001
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: KhataTransactionType.values.map((t) {
                    return ChoiceChip(
                      label: Text(t.label, style: const TextStyle(fontSize: 12)),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                CustomTextField(
                  label: 'Amount',
                  controller: _amountController,
                  prefixIcon: Icons.attach_money_rounded,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
                ),
                const SizedBox(height: 14),

                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now(),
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
                  label: 'Description',
                  controller: _descriptionController,
                  prefixIcon: Icons.description_outlined,
                  validator: (v) => Validators.required(v, field: 'Description'),
                ),
                const SizedBox(height: 14),

                if (_type.requiresReason) ...[ // FR-LEDGER-017
                  CustomTextField(
                    label: 'Reason for Adjustment',
                    controller: _reasonController,
                    prefixIcon: Icons.info_outline,
                    validator: (v) => Validators.required(v, field: 'Reason'),
                  ),
                  const SizedBox(height: 14),
                ],

                CustomTextField( // FR-LEDGER-012
                  label: 'Notes (Optional)',
                  controller: _notesController,
                  prefixIcon: Icons.note_alt_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 14),

                OutlinedButton.icon( // FR-LEDGER-013
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Attachment picker goes here (file_picker + Supabase Storage, max 10MB)')),
                  ),
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Attach Document (Optional)'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 28),

                CustomButton(
                  label: 'Save Entry',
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