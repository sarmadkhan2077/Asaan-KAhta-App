import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../feature/inventory/inventory_models.dart';
import '../providers/inventory_provider.dart';

/// FR-INV-013 – Warehouse Management: list + add. Each product is
/// assigned to one warehouse (see Product.warehouseId); this screen
/// manages the warehouse list itself.
class WarehousesScreen extends ConsumerWidget {
  const WarehousesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warehouses = ref.watch(inventoryProvider).warehouses;
    final products = ref.watch(inventoryProvider).products;

    return Scaffold(
      appBar: AppBar(title: const Text('Warehouses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddWarehouseSheet(context, ref),
        icon: const Icon(Icons.add_business_outlined),
        label: const Text('Add Warehouse'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: warehouses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final w = warehouses[index];
          final productCount = products.where((p) => p.warehouseId == w.id).length;
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.warehouse_outlined, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('${w.code} · ${w.address}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      if (w.manager != null) Text('Manager: ${w.manager}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Text('$productCount products', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddWarehouseSheet(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final codeController = TextEditingController();
    final addressController = TextEditingController();
    final managerController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Warehouse', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              CustomTextField(label: 'Warehouse Name', controller: nameController, validator: (v) => Validators.required(v, field: 'Name')),
              const SizedBox(height: 12),
              CustomTextField(label: 'Code', controller: codeController, validator: (v) => Validators.required(v, field: 'Code')),
              const SizedBox(height: 12),
              CustomTextField(label: 'Address', controller: addressController, validator: (v) => Validators.required(v, field: 'Address')),
              const SizedBox(height: 12),
              CustomTextField(label: 'Manager (Optional)', controller: managerController),
              const SizedBox(height: 20),
              CustomButton(
                label: 'Add Warehouse',
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  ref.read(inventoryProvider.notifier).addWarehouse(Warehouse(
                    id: 'WH-${DateTime.now().millisecondsSinceEpoch}',
                    name: nameController.text.trim(),
                    code: codeController.text.trim(),
                    address: addressController.text.trim(),
                    manager: managerController.text.trim().isEmpty ? null : managerController.text.trim(),
                  ));
                  Navigator.pop(sheetContext);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}