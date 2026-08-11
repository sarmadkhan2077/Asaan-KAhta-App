import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../presentation/providers/auth_provider.dart';
import '../../feature/inventory/inventory_models.dart';
import '../providers/inventory_provider.dart';

/// FR-INV-001 (Add) + FR-INV-002 (Edit). Per FR-INV-002, stock is NOT
/// editable here directly (except Initial Stock when creating) — stock
/// changes go through the dedicated Stock Adjustment screen instead,
/// so every stock change is always logged with a reason.
class AddEditProductScreen extends ConsumerStatefulWidget {
  final Product? existing;
  const AddEditProductScreen({super.key, this.existing});

  @override
  ConsumerState<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sku;
  late final TextEditingController _barcode;
  late final TextEditingController _purchasePrice;
  late final TextEditingController _sellingPrice;
  late final TextEditingController _initialStock;
  late final TextEditingController _minStock;
  late final TextEditingController _description;
  late final TextEditingController _customCategory;
  late final TextEditingController _customBrand;

  String? _category;
  String? _brand;
  String _unit = kDefaultUnits.first;
  String? _warehouseId;
  bool _isSaving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _name = TextEditingController(text: p?.name);
    _sku = TextEditingController(text: p?.sku);
    _barcode = TextEditingController(text: p?.barcode);
    _purchasePrice = TextEditingController(text: p?.purchasePrice.toStringAsFixed(0) ?? '0');
    _sellingPrice = TextEditingController(text: p?.sellingPrice.toStringAsFixed(0) ?? '0');
    _initialStock = TextEditingController(text: p?.currentStock.toString() ?? '0');
    _minStock = TextEditingController(text: p?.minStockLevel.toString() ?? '0');
    _description = TextEditingController(text: p?.description);
    _customCategory = TextEditingController();
    _customBrand = TextEditingController();
    _category = p?.category;
    _brand = p?.brand;
    if (p != null) _unit = p.unit;
    _warehouseId = p?.warehouseId;
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a category'), backgroundColor: AppColors.error));
      return;
    }
    if (_warehouseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a warehouse'), backgroundColor: AppColors.error));
      return;
    }
    // Business Rule 3/4 – SKU and Barcode must be unique within the business
    final existingSku = ref.read(inventoryProvider).products.where((p) => p.sku == _sku.text.trim() && p.id != widget.existing?.id);
    if (existingSku.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A product with this SKU already exists'), backgroundColor: AppColors.error));
      return;
    }
    if (_barcode.text.trim().isNotEmpty) {
      final existingBarcode = ref.read(inventoryProvider).products.where((p) => p.barcode == _barcode.text.trim() && p.id != widget.existing?.id);
      if (existingBarcode.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A product with this barcode already exists'), backgroundColor: AppColors.error));
        return;
      }
    }

    setState(() => _isSaving = true);
    final userName = ref.read(authProvider).userName ?? 'You';
    final notifier = ref.read(inventoryProvider.notifier);

    if (_isEdit) {
      final updated = widget.existing!.copyWith(
        name: _name.text.trim(), sku: _sku.text.trim(), barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
        category: _category, brand: _brand, unit: _unit, purchasePrice: double.tryParse(_purchasePrice.text) ?? 0,
        sellingPrice: double.tryParse(_sellingPrice.text) ?? 0, minStockLevel: int.tryParse(_minStock.text) ?? 0,
        description: _description.text.trim(),
      );
      await notifier.updateProduct(updated, editedBy: userName);
    } else {
      await notifier.addProduct(
        Product(
          id: '', name: _name.text.trim(), sku: _sku.text.trim(), barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
          category: _category!, brand: _brand, unit: _unit, purchasePrice: double.tryParse(_purchasePrice.text) ?? 0,
          sellingPrice: double.tryParse(_sellingPrice.text) ?? 0, currentStock: int.tryParse(_initialStock.text) ?? 0,
          minStockLevel: int.tryParse(_minStock.text) ?? 0, warehouseId: _warehouseId!,
          description: _description.text.trim().isEmpty ? null : _description.text.trim(), createdDate: DateTime.now(),
        ),
        createdBy: userName,
      );
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isEdit ? 'Product updated' : 'Product added to inventory')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryState = ref.watch(inventoryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Product' : 'Add Product')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FR-INV-015 – image placeholder
                Center(
                  child: Container(
                    width: 90, height: 90,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
                    child: Stack(
                      children: [
                        const Center(child: Icon(Icons.inventory_2_outlined, size: 36, color: AppColors.primary)),
                        Positioned(
                          bottom: 4, right: 4,
                          child: CircleAvatar(
                            radius: 13, backgroundColor: AppColors.primary,
                            child: IconButton(
                              padding: EdgeInsets.zero, icon: const Icon(Icons.camera_alt_rounded, size: 13, color: Colors.white),
                              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Image upload goes here (image_picker + Supabase Storage, max 10MB)')),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                CustomTextField(label: 'Product Name', controller: _name, prefixIcon: Icons.label_outline, validator: (v) => Validators.required(v, field: 'Product name')),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: CustomTextField(label: 'SKU', controller: _sku, validator: (v) => Validators.required(v, field: 'SKU'))),
                    const SizedBox(width: 12),
                    Expanded(child: CustomTextField(label: 'Barcode (Optional)', controller: _barcode)), // FR-INV-007
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Barcode scanner goes here (mobile_scanner package)'))),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                    label: const Text('Scan Barcode', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(height: 14),

                const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)), // FR-INV-005
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    ...inventoryState.categories.map((c) => ChoiceChip(label: Text(c.name, style: const TextStyle(fontSize: 12)), selected: _category == c.name, onSelected: (_) => setState(() => _category = c.name))),
                    ActionChip(avatar: const Icon(Icons.add, size: 14), label: const Text('Custom', style: TextStyle(fontSize: 12)), onPressed: _showAddCategoryDialog),
                  ],
                ),
                const SizedBox(height: 14),

                const Text('Brand (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)), // FR-INV-006
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    ...inventoryState.brands.map((b) => ChoiceChip(label: Text(b.name, style: const TextStyle(fontSize: 12)), selected: _brand == b.name, onSelected: (_) => setState(() => _brand = b.name))),
                    ActionChip(avatar: const Icon(Icons.add, size: 14), label: const Text('Custom', style: TextStyle(fontSize: 12)), onPressed: _showAddBrandDialog),
                  ],
                ),
                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  value: _unit,
                  decoration: InputDecoration(labelText: 'Unit', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: kDefaultUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                  onChanged: (v) => setState(() => _unit = v!),
                ),
                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  value: _warehouseId,
                  decoration: InputDecoration(labelText: 'Warehouse', prefixIcon: const Icon(Icons.warehouse_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: inventoryState.warehouses.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) => setState(() => _warehouseId = v),
                  validator: (v) => v == null ? 'Please select a warehouse' : null,
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(child: CustomTextField(label: 'Purchase Price', controller: _purchasePrice, prefixIcon: Icons.shopping_bag_outlined, keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Purchase price'))),
                    const SizedBox(width: 12),
                    Expanded(child: CustomTextField(label: 'Selling Price', controller: _sellingPrice, prefixIcon: Icons.sell_outlined, keyboardType: TextInputType.number, validator: (v) => Validators.positiveNumber(v, field: 'Selling price'))),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (!_isEdit)
                      Expanded(child: CustomTextField(label: 'Initial Stock', controller: _initialStock, prefixIcon: Icons.inventory_outlined, keyboardType: TextInputType.number)),
                    if (!_isEdit) const SizedBox(width: 12),
                    Expanded(child: CustomTextField(label: 'Minimum Stock Level', controller: _minStock, prefixIcon: Icons.warning_amber_outlined, keyboardType: TextInputType.number)),
                  ],
                ),
                const SizedBox(height: 14),

                CustomTextField(label: 'Description (Optional)', controller: _description, prefixIcon: Icons.description_outlined, maxLines: 3),
                const SizedBox(height: 28),

                CustomButton(label: _isEdit ? 'Save Changes' : 'Add Product', isLoading: _isSaving, onPressed: _handleSave),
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
        content: TextField(controller: _customCategory, decoration: const InputDecoration(hintText: 'Category name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (_customCategory.text.trim().isNotEmpty) {
                ref.read(inventoryProvider.notifier).addCategory(_customCategory.text.trim());
                setState(() => _category = _customCategory.text.trim());
                _customCategory.clear();
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAddBrandDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Custom Brand'),
        content: TextField(controller: _customBrand, decoration: const InputDecoration(hintText: 'Brand name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (_customBrand.text.trim().isNotEmpty) {
                ref.read(inventoryProvider.notifier).addBrand(_customBrand.text.trim());
                setState(() => _brand = _customBrand.text.trim());
                _customBrand.clear();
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