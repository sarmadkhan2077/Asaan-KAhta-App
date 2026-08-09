import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/supplier/supplier_model.dart';
import '../providers/supplier_provider.dart';

/// FR-SUP-001 (Add) + FR-SUP-002 (Edit) in one screen, same pattern as
/// AddEditCustomerScreen.
class AddEditSupplierScreen extends ConsumerStatefulWidget {
  final Supplier? existing;
  const AddEditSupplierScreen({super.key, this.existing});

  @override
  ConsumerState<AddEditSupplierScreen> createState() => _AddEditSupplierScreenState();
}

class _AddEditSupplierScreenState extends ConsumerState<AddEditSupplierScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _company;
  late final TextEditingController _mobile;
  late final TextEditingController _whatsapp;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _openingBalance;
  late final TextEditingController _notes;
  String _category = 'Raw Material';
  bool _isSaving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _name = TextEditingController(text: s?.name);
    _company = TextEditingController(text: s?.companyName);
    _mobile = TextEditingController(text: s?.mobile);
    _whatsapp = TextEditingController(text: s?.whatsapp);
    _email = TextEditingController(text: s?.email);
    _address = TextEditingController(text: s?.address);
    _city = TextEditingController(text: s?.city);
    _openingBalance = TextEditingController(text: s?.openingBalance.toStringAsFixed(0) ?? '0');
    _notes = TextEditingController(text: s?.notes);
    if (s != null) _category = s.category;
  }

  @override
  void dispose() {
    for (final ctrl in [_name, _company, _mobile, _whatsapp, _email, _address, _city, _openingBalance, _notes]) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final notifier = ref.read(supplierProvider.notifier);
    if (_isEdit) {
      final updated = widget.existing!.copyWith(
        name: _name.text.trim(),
        companyName: _company.text.trim(),
        mobile: _mobile.text.trim(),
        whatsapp: _whatsapp.text.trim(),
        email: _email.text.trim(),
        address: _address.text.trim(),
        city: _city.text.trim(),
        category: _category,
        notes: _notes.text.trim(),
      );
      await notifier.updateSupplier(updated);
    } else {
      await notifier.addSupplier(Supplier(
        id: '',
        name: _name.text.trim(),
        companyName: _company.text.trim().isEmpty ? null : _company.text.trim(),
        mobile: _mobile.text.trim(),
        whatsapp: _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
        address: _address.text.trim(),
        city: _city.text.trim(),
        category: _category,
        openingBalance: double.tryParse(_openingBalance.text) ?? 0,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        outstandingBalance: double.tryParse(_openingBalance.text) ?? 0,
        totalPurchases: 0,
        totalPayments: 0,
        createdDate: DateTime.now(),
      ));
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Supplier updated' : 'Supplier successfully created')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Supplier' : 'Add Supplier')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  label: 'Supplier Name',
                  controller: _name,
                  prefixIcon: Icons.person_outline,
                  validator: (v) => Validators.required(v, field: 'Supplier name'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Company Name (Optional)',
                  controller: _company,
                  prefixIcon: Icons.apartment_outlined,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Mobile Number',
                  controller: _mobile,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'WhatsApp Number (Optional)',
                  controller: _whatsapp,
                  prefixIcon: Icons.chat_bubble_outline,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Email Address (Optional)',
                  controller: _email,
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v == null || v.isEmpty ? null : Validators.email(v),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Address',
                  controller: _address,
                  prefixIcon: Icons.location_on_outlined,
                  validator: (v) => Validators.required(v, field: 'Address'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'City',
                  controller: _city,
                  prefixIcon: Icons.location_city_outlined,
                  validator: (v) => Validators.required(v, field: 'City'),
                ),
                const SizedBox(height: 14),

                const Text('Supplier Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Raw Material', 'Hardware & Fittings', 'Transport & Logistics', 'Packaging', 'Other']
                      .map((cat) => ChoiceChip(
                    label: Text(cat, style: const TextStyle(fontSize: 12)),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                  ))
                      .toList(),
                ),
                const SizedBox(height: 14),

                if (!_isEdit)
                  CustomTextField(
                    label: 'Opening Balance',
                    controller: _openingBalance,
                    prefixIcon: Icons.account_balance_wallet_outlined,
                    keyboardType: TextInputType.number,
                  ),
                if (!_isEdit) const SizedBox(height: 14),

                CustomTextField(
                  label: 'Notes (Optional)',
                  controller: _notes,
                  prefixIcon: Icons.note_alt_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 28),

                CustomButton(
                  label: _isEdit ? 'Save Changes' : 'Add Supplier',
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