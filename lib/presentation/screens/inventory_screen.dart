import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/inventory/inventory_models.dart';
import '../providers/inventory_provider.dart';
import 'add_edit_product_screen.dart';
import 'product_detail_screen.dart';
import 'warehouses_screen.dart';

/// FR-INV-004 – View products (list)
/// FR-INV-016 – Inventory Valuation (header card)
/// FR-INV-017/018 – Search & Filter
class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inventoryProvider);
    final notifier = ref.read(inventoryProvider.notifier);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          IconButton(
            icon: const Icon(Icons.warehouse_outlined),
            tooltip: 'Warehouses',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WarehousesScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditProductScreen())),
        icon: const Icon(Icons.add_box_outlined),
        label: const Text('Add Product'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildValuationCard(state, currency),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by name, SKU, barcode…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip(ref, 'All', InventoryFilter.all),
                _filterChip(ref, 'Low Stock', InventoryFilter.lowStock),
                _filterChip(ref, 'Out of Stock', InventoryFilter.outOfStock),
                _filterChip(ref, 'Active', InventoryFilter.active),
                _filterChip(ref, 'Archived', InventoryFilter.archived),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildList(context, state, currency)),
        ],
      ),
    );
  }

  Widget _buildValuationCard(InventoryState state, NumberFormat currency) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Inventory Value (Selling Price)', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(currency.format(state.totalValueSelling), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat('Cost Value', currency.format(state.totalValueCost)),
              _stat('Est. Profit', currency.format(state.estimatedProfit)),
              _stat('Total Units', '${state.totalStockQuantity}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5), overflow: TextOverflow.ellipsis),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 9.5)),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, InventoryState state, NumberFormat currency) {
    final products = state.visibleProducts;
    if (products.isEmpty) {
      return const Center(child: Text('No products found', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: products.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final p = products[index];
        final stockColor = p.isOutOfStock ? AppColors.error : (p.isLowStock ? AppColors.warning : AppColors.success);

        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${p.sku} · ${p.category}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      Text(currency.format(p.sellingPrice), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: stockColor.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                      child: Text('${p.currentStock} ${p.unit}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: stockColor)),
                    ),
                    if (p.isOutOfStock) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Out of stock', style: TextStyle(fontSize: 9.5, color: AppColors.error)))
                    else if (p.isLowStock) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Low stock', style: TextStyle(fontSize: 9.5, color: AppColors.warning))),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filterChip(WidgetRef ref, String label, InventoryFilter value) {
    final current = ref.watch(inventoryProvider).filter;
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => ref.read(inventoryProvider.notifier).setFilter(value),
      ),
    );
  }
}