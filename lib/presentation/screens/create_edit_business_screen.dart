import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/business/domain/business_model.dart';
import '../providers/business_provider.dart';

/// FR-BUS-001 (Create) + FR-BUS-003 (Edit) in one screen.
/// Sections match the SRS field groupings exactly:
/// Identity -> Type (008) -> Address (006) -> Contact (007) ->
/// Regional: Currency/Language/Timezone (009/010/011) -> Tax (012).
class CreateEditBusinessScreen extends ConsumerStatefulWidget {
  final Business? existing;
  const CreateEditBusinessScreen({super.key, this.existing});

  @override
  ConsumerState<CreateEditBusinessScreen> createState() => _CreateEditBusinessScreenState();
}

class _CreateEditBusinessScreenState extends ConsumerState<CreateEditBusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _street;
  late final TextEditingController _city;
  late final TextEditingController _country;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _taxName;
  late final TextEditingController _taxPercent;
  String _businessType = kBusinessTypes.first;
  String _currency = kCurrencies.first;
  String _language = 'English';
  String _timeZone = 'Asia/Karachi (GMT+5)';
  bool _taxEnabled = false;
  bool _isSaving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _name = TextEditingController(text: b?.name);
    _street = TextEditingController(text: b?.streetAddress);
    _city = TextEditingController(text: b?.city);
    _country = TextEditingController(text: b?.country ?? 'Pakistan');
    _phone = TextEditingController(text: b?.phone);
    _email = TextEditingController(text: b?.email);
    _taxName = TextEditingController(text: b?.taxName);
    _taxPercent = TextEditingController(text: b?.taxPercentage.toStringAsFixed(0) ?? '0');
    if (b != null) {
      _businessType = b.businessType;
      _currency = b.currency;
      _language = b.language;
      _timeZone = b.timeZone;
      _taxEnabled = b.taxEnabled;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _street, _city, _country, _phone, _email, _taxName, _taxPercent]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final notifier = ref.read(businessProvider.notifier);
    if (_isEdit) {
      // FR-BUS-003
      final updated = widget.existing!.copyWith(
        name: _name.text.trim(),
        businessType: _businessType,
        streetAddress: _street.text.trim(),
        city: _city.text.trim(),
        country: _country.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        currency: _currency,
        language: _language,
        timeZone: _timeZone,
        taxEnabled: _taxEnabled,
        taxName: _taxEnabled ? _taxName.text.trim() : null,
        taxPercentage: _taxEnabled ? (double.tryParse(_taxPercent.text) ?? 0) : 0,
      );
      await notifier.updateBusiness(updated);
    } else {
      // FR-BUS-001
      await notifier.createBusiness(Business(
        id: '',
        name: _name.text.trim(),
        businessType: _businessType,
        streetAddress: _street.text.trim(),
        city: _city.text.trim(),
        country: _country.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        currency: _currency,
        language: _language,
        timeZone: _timeZone,
        taxEnabled: _taxEnabled,
        taxName: _taxEnabled ? _taxName.text.trim() : null,
        taxPercentage: _taxEnabled ? (double.tryParse(_taxPercent.text) ?? 0) : 0,
        createdDate: DateTime.now(),
      ));
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Business updated' : 'Business profile created successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Business' : 'Create Business')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FR-BUS-002/005 – Logo placeholder
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: AppColors.primaryLight,
                        child: const Icon(Icons.storefront_rounded, size: 36, color: AppColors.primary),
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.primary,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Logo upload goes here (image_picker + Supabase Storage)')),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                _sectionLabel('Business Identity'),
                CustomTextField(
                  label: 'Business Name',
                  controller: _name,
                  prefixIcon: Icons.badge_outlined,
                  validator: (v) => Validators.required(v, field: 'Business name'),
                ),
                const SizedBox(height: 14),

                const Text('Business Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)), // FR-BUS-008
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: kBusinessTypes.map((type) {
                    return ChoiceChip(
                      label: Text(type, style: const TextStyle(fontSize: 12)),
                      selected: _businessType == type,
                      onSelected: (_) => setState(() => _businessType = type),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                _sectionLabel('Address'), // FR-BUS-006
                CustomTextField(
                  label: 'Street Address',
                  controller: _street,
                  prefixIcon: Icons.location_on_outlined,
                  validator: (v) => Validators.required(v, field: 'Street address'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        label: 'City',
                        controller: _city,
                        validator: (v) => Validators.required(v, field: 'City'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        label: 'Country',
                        controller: _country,
                        validator: (v) => Validators.required(v, field: 'Country'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                _sectionLabel('Contact Information'), // FR-BUS-007
                CustomTextField(
                  label: 'Phone Number',
                  controller: _phone,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Email Address',
                  controller: _email,
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 20),

                _sectionLabel('Regional Settings'),
                Row(
                  children: [
                    Expanded(child: _dropdown('Currency', _currency, kCurrencies, (v) => setState(() => _currency = v!))), // FR-BUS-009
                    const SizedBox(width: 12),
                    Expanded(child: _dropdown('Language', _language, const ['English', 'Urdu'], (v) => setState(() => _language = v!))), // FR-BUS-010
                  ],
                ),
                const SizedBox(height: 14),
                _dropdown( // FR-BUS-011
                  'Time Zone', _timeZone,
                  const ['Asia/Karachi (GMT+5)', 'Asia/Dubai (GMT+4)', 'UTC (GMT+0)'],
                      (v) => setState(() => _timeZone = v!),
                ),
                const SizedBox(height: 20),

                _sectionLabel('Tax Configuration'), // FR-BUS-012
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable Tax', style: TextStyle(fontSize: 13.5)),
                  value: _taxEnabled,
                  onChanged: (v) => setState(() => _taxEnabled = v),
                ),
                if (_taxEnabled) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          label: 'Tax Name (e.g. GST)',
                          controller: _taxName,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomTextField(
                          label: 'Tax %',
                          controller: _taxPercent,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                CustomButton(
                  label: _isEdit ? 'Save Changes' : 'Create Business',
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

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary)),
  );

  Widget _dropdown(String label, String value, List<String> options, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: options.map((o) => DropdownMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 13)))).toList(),
      onChanged: onChanged,
    );
  }
}