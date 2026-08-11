import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../../feature/inventory/inventory_models.dart';
import '../providers/inventory_provider.dart';

/// FR-INV-014 – Warehouse Transfer: reduces stock in source, increases
/// in destination, and creates two linked movement records.
class WarehouseTransferScreen extends ConsumerStatefulWidget {
  final Product product;
  const WarehouseTransferScreen({super.key, required this.product});

  @override
  ConsumerState<WarehouseTransferScreen> createState() => _WarehouseTransferScreenState();
}

class _WarehouseTransferScreenState extends ConsumerState<WarehouseTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  String? _destinationWarehouseId;
  bool _isSaving = false;

  Future<void> _handleTransfer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_destinationWarehouseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a destination warehouse'), backgroundColor: AppColors.error));
      return;
    }
    setState(() => _isSaving = true);

    final userName = ref.read(authProvider).userName ?? 'You';
    final success = await ref.read(inventoryProvider.notifier).transferWarehouse(
      productId: widget.product.id,
      toWarehouseId: _destinationWarehouseId!,
      quantity: int.parse(_quantityController.text),
      userName: userName,
    );

    if (mounted) {
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stock transferred')));
      } else {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not enough stock to transfer'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehouses = ref.watch(inventoryProvider).warehouses.where((w) => w.id != widget.product.warehouseId).toList();
    final currentWarehouse = ref.watch(inventoryProvider).warehouses.firstWhere((w) => w.id == widget.product.warehouseId);

    return Scaffold(
      appBar: AppBar(title: const Text('Transfer Stock')),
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
                      Text('From: ${currentWarehouse.name} · Stock: ${widget.product.currentStock} ${widget.product.unit}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                DropdownButtonFormField<String>(
                  value: _destinationWarehouseId,
                  decoration: InputDecoration(labelText: 'Destination Warehouse', prefixIcon: const Icon(Icons.warehouse_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: warehouses.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) => setState(() => _destinationWarehouseId = v),
                  validator: (v) => v == null ? 'Please select a warehouse' : null,
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  label: 'Quantity to Transfer', controller: _quantityController, prefixIcon: Icons.numbers_rounded,
                  keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Quantity'),
                ),
                const SizedBox(height: 28),

                CustomButton(label: 'Confirm Transfer', isLoading: _isSaving, onPressed: _handleTransfer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}