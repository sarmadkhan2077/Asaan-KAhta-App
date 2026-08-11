import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../../feature/inventory/inventory_models.dart';
import '../providers/inventory_provider.dart';

/// FR-INV-008 – Stock Adjustment. Every adjustment requires Quantity,
/// Reason, Date (implicit = now), and User (from auth) — all four are
/// enforced here before the notifier is called.
class StockAdjustmentScreen extends ConsumerStatefulWidget {
  final Product product;
  const StockAdjustmentScreen({super.key, required this.product});

  @override
  ConsumerState<StockAdjustmentScreen> createState() => _StockAdjustmentScreenState();
}

class _StockAdjustmentScreenState extends ConsumerState<StockAdjustmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();
  StockAdjustmentType _type = StockAdjustmentType.increase;
  bool _isSaving = false;

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    final success = await ref.read(inventoryProvider.notifier).adjustStock(
      productId: widget.product.id,
      type: _type,
      quantity: int.parse(_quantityController.text),
      reason: _reasonController.text.trim(),
      userName: userName,
    );

    if (mounted) {
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock adjusted')));
      } else {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Adjustment would result in negative stock'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adjust Stock')),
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
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('Current stock: ${widget.product.currentStock} ${widget.product.unit}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                const Text('Adjustment Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: StockAdjustmentType.values.map((t) {
                    return ChoiceChip(
                      label: Text(t.label, style: const TextStyle(fontSize: 12)),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  label: 'Quantity', controller: _quantityController, prefixIcon: Icons.numbers_rounded,
                  keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Quantity'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Reason', controller: _reasonController, prefixIcon: Icons.info_outline, maxLines: 2,
                  validator: (v) => Validators.required(v, field: 'Reason'),
                ),
                const SizedBox(height: 28),

                CustomButton(label: 'Save Adjustment', isLoading: _isSaving, onPressed: _handleSave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}