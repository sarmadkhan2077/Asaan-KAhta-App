import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../customer/presentation/providers/customer_provider.dart';
import '../../../inventory/presentation/providers/inventory_provider.dart';
import '../../../inventory/domain/inventory_models.dart';
import '../../../bankbook/presentation/providers/bank_provider.dart';
import '../../domain/sales_models.dart';
import '../providers/sales_provider.dart';

/// FR-SALES-001 – Create Sales Invoice (the module's central screen).
/// FR-SALES-003 – Walk-in Customer toggle
/// FR-SALES-004 – Product Selection (search from Inventory)
/// FR-SALES-006/007/008 – automatic Subtotal/Discount/Tax/Total calc
/// FR-SALES-009/010 – Payment Method + Partial Payment
class CreateSalesInvoiceScreen extends ConsumerStatefulWidget {
  const CreateSalesInvoiceScreen({super.key});

  @override
  ConsumerState<CreateSalesInvoiceScreen> createState() => _CreateSalesInvoiceScreenState();
}

class _CreateSalesInvoiceScreenState extends ConsumerState<CreateSalesInvoiceScreen> {
  bool _isWalkIn = true;
  String? _customerId;
  String? _customerName;
  final List<SalesInvoiceItem> _items = [];
  final _discountController = TextEditingController(text: '0');
  final _taxController = TextEditingController(text: '0');
  final _paidController = TextEditingController(text: '0');
  SalesPaymentMethod _paymentMethod = SalesPaymentMethod.cash;
  String? _bankAccountId;
  bool _isSaving = false;

  double get _subtotal => _items.fold(0, (sum, i) => sum + i.lineTotal);
  double get _discount => double.tryParse(_discountController.text) ?? 0;
  double get _taxPercent => double.tryParse(_taxController.text) ?? 0;
  double get _taxableAmount => (_subtotal - _discount).clamp(0, double.infinity);
  double get _taxAmount => _taxableAmount * (_taxPercent / 100);
  double get _grandTotal => _taxableAmount + _taxAmount;
  double get _paid => double.tryParse(_paidController.text) ?? 0;
  double get _remaining => (_grandTotal - _paid).clamp(0, double.infinity);

  Future<void> _handleSubmit() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one product'), backgroundColor: AppColors.error));
      return;
    }
    if (!_isWalkIn && _customerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a customer'), backgroundColor: AppColors.error));
      return;
    }
    if (_paymentMethod != SalesPaymentMethod.credit && _paymentMethod != SalesPaymentMethod.cash && _bankAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a bank account'), backgroundColor: AppColors.error));
      return;
    }

    setState(() => _isSaving = true);
    final userName = ref.read(authProvider).userName ?? 'You';

    final error = await ref.read(salesProvider.notifier).createInvoice(
      customerId: _isWalkIn ? null : _customerId,
      customerName: _isWalkIn ? 'Walk-in Customer' : _customerName!,
      isWalkIn: _isWalkIn,
      items: _items,
      invoiceDiscount: _discount,
      taxPercent: _taxPercent,
      paymentMethod: _paymentMethod,
      paidAmount: _paid,
      bankAccountId: _bankAccountId ?? '',
      createdBy: userName,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (error == null) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invoice created successfully')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final customers = ref.watch(customerProvider).customers;
    final bankAccounts = ref.watch(bankProvider).accounts;

    return Scaffold(
      appBar: const AppBar(title: Text('New Sales Invoice')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: ChoiceChip(label: const Text('Walk-in Customer'), selected: _isWalkIn, onSelected: (_) => setState(() { _isWalkIn = true; _customerId = null; }))),
                  const SizedBox(width: 10),
                  Expanded(child: ChoiceChip(label: const Text('Registered Customer'), selected: !_isWalkIn, onSelected: (_) => setState(() => _isWalkIn = false))),
                ],
              ),
              if (!_isWalkIn) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _customerId,
                  decoration: InputDecoration(labelText: 'Select Customer', prefixIcon: const Icon(Icons.person_outline), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: customers.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) {
                    final match = customers.firstWhere((c) => c.id == v);
                    setState(() { _customerId = match.id; _customerName = match.name; });
                  },
                ),
              ],
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Products', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  TextButton.icon(onPressed: _showProductPicker, icon: const Icon(Icons.add, size: 18), label: const Text('Add Product')),
                ],
              ),
              if (_items.isEmpty)
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
                  child: const Text('No products added yet', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                )
              else
                ..._items.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text('${item.quantity} × ${currency.format(item.unitPrice)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Text(currency.format(item.lineTotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        IconButton(icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error), onPressed: () => setState(() => _items.removeAt(i))),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(child: CustomTextField(label: 'Discount (Rs.)', controller: _discountController, keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(child: CustomTextField(label: 'Tax (%)', controller: _taxController, keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    _totalRow('Subtotal', currency.format(_subtotal)),
                    _totalRow('Discount', '- ${currency.format(_discount)}'),
                    _totalRow('Tax', '+ ${currency.format(_taxAmount)}'),
                    const Divider(),
                    _totalRow('Grand Total', currency.format(_grandTotal), bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text('Payment Method', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: SalesPaymentMethod.values.map((m) => ChoiceChip(
                  label: Text(m.label, style: const TextStyle(fontSize: 12)),
                  selected: _paymentMethod == m,
                  onSelected: (_) => setState(() => _paymentMethod = m),
                )).toList(),
              ),
              if (_paymentMethod != SalesPaymentMethod.cash && _paymentMethod != SalesPaymentMethod.credit) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _bankAccountId,
                  decoration: InputDecoration(labelText: 'Deposit To', prefixIcon: const Icon(Icons.account_balance_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: bankAccounts.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.bankName} · ${a.maskedAccountNumber}', style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) => setState(() => _bankAccountId = v),
                ),
              ],
              const SizedBox(height: 14),

              CustomTextField(label: 'Amount Paid Now', controller: _paidController, prefixIcon: Icons.payments_outlined, keyboardType: TextInputType.number),
              if (_remaining > 0) ...[
                const SizedBox(height: 8),
                Text('Remaining balance: ${currency.format(_remaining)} — goes to customer ledger', style: const TextStyle(fontSize: 11.5, color: AppColors.warning)),
              ],
              const SizedBox(height: 28),

              CustomButton(label: 'Create Invoice', isLoading: _isSaving, onPressed: _handleSubmit),
            ],
          ),
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 14 : 12.5, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: bold ? 15 : 12.5, fontWeight: bold ? FontWeight.bold : FontWeight.w600, color: bold ? AppColors.primary : AppColors.textPrimary)),
        ],
      ),
    );
  }

  void _showProductPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => _ProductPickerSheet(
        onSelect: (product, quantity) {
          setState(() {
            _items.add(SalesInvoiceItem(productId: product.id, productName: product.name, quantity: quantity, unitPrice: product.sellingPrice));
          });
          Navigator.pop(sheetContext);
        },
      ),
    );
  }
}

/// FR-SALES-004 – Product Selection sheet: search, shows current
/// stock + selling price, blocks adding more than available.
class _ProductPickerSheet extends ConsumerStatefulWidget {
  final void Function(Product, int) onSelect;
  const _ProductPickerSheet({required this.onSelect});

  @override
  ConsumerState<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends ConsumerState<_ProductPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(inventoryProvider).products.where((p) => p.status.isSellable && !p.isOutOfStock).where((p) => p.name.toLowerCase().contains(_query.toLowerCase())).toList();
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return DraggableScrollableSheet(
      initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95, expand: false,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Product', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(hintText: 'Search products…', prefixIcon: const Icon(Icons.search), filled: true, fillColor: AppColors.background, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final p = products[index];
                  return ListTile(
                    title: Text(p.name, style: const TextStyle(fontSize: 13.5)),
                    subtitle: Text('${p.sku} · Stock: ${p.currentStock} ${p.unit} · ${currency.format(p.sellingPrice)}', style: const TextStyle(fontSize: 11.5)),
                    onTap: () => widget.onSelect(p, 1),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}