import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../feature/inventory/inventory_models.dart';
import '../providers/inventory_provider.dart';
import 'add_edit_product_screen.dart';
import 'stock_adjustment_screen.dart';
import 'warehouse_transfer_screen.dart';

/// FR-INV-004 – View Product Details
/// FR-INV-003 – Archive Product (with transaction-history guard)
/// FR-INV-010 – Stock Movement History (tab)
class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(inventoryProvider);
    final product = state.products.firstWhere((p) => p.id == widget.productId);
    final warehouse = state.warehouses.where((w) => w.id == product.warehouseId).firstOrNull;
    final movements = state.movements.where((m) => m.productId == product.id).toList()..sort((a, b) => b.date.compareTo(a.date));
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final stockColor = product.isOutOfStock ? AppColors.error : (product.isLowStock ? AppColors.warning : AppColors.success);

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditProductScreen(existing: product)))),
          IconButton(icon: const Icon(Icons.archive_outlined, color: AppColors.error), onPressed: () => _confirmArchive(context, product)),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${product.sku} · ${product.category}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          if (product.barcode != null) Text('Barcode: ${product.barcode}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          const SizedBox(height: 6),
                          StatusBadge(status: product.status.label),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: stockColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                          child: Text('${product.currentStock} ${product.unit}', style: TextStyle(fontWeight: FontWeight.bold, color: stockColor)),
                        ),
                        const SizedBox(height: 2),
                        Text('Min: ${product.minStockLevel}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _stat('Purchase Price', currency.format(product.purchasePrice)),
                    _stat('Selling Price', currency.format(product.sellingPrice)),
                    _stat('Profit Margin', '${product.profitMargin.toStringAsFixed(1)}%'),
                  ],
                ),
                if (warehouse != null) ...[
                  const SizedBox(height: 10),
                  Row(children: [const Icon(Icons.warehouse_outlined, size: 14, color: AppColors.textSecondary), const SizedBox(width: 6), Text(warehouse.name, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))]),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        label: 'Adjust Stock', icon: Icons.tune_rounded,
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StockAdjustmentScreen(product: product))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        label: 'Transfer', icon: Icons.swap_horiz_rounded, isOutlined: true,
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WarehouseTransferScreen(product: product))),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary, unselectedLabelColor: AppColors.textSecondary, indicatorColor: AppColors.primary,
            tabs: const [Tab(text: 'Details'), Tab(text: 'Stock History')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildDetailsTab(product), _buildMovementsTab(movements)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildDetailsTab(Product product) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (product.brand != null) _row('Brand', product.brand!),
        _row('Unit', product.unit),
        _row('Created', DateFormat('d MMM yyyy').format(product.createdDate)),
        const SizedBox(height: 12),
        const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 6),
        Text(product.description?.isNotEmpty == true ? product.description! : 'No description added', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildMovementsTab(List<StockMovement> movements) {
    if (movements.isEmpty) {
      return const Center(child: Text('No stock movements recorded', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: movements.length,
      separatorBuilder: (_, __) => const Divider(height: 18),
      itemBuilder: (context, index) {
        final m = movements[index];
        final isIn = m.quantityIn > 0;
        return Row(
          children: [
            Icon(isIn ? Icons.south_west_rounded : Icons.north_east_rounded, size: 16, color: isIn ? AppColors.credit : AppColors.debit),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.type, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  Text('${DateFormat('d MMM yyyy, h:mm a').format(m.date)} · ${m.userName}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${isIn ? '+' : '-'}${isIn ? m.quantityIn : m.quantityOut}', style: TextStyle(fontWeight: FontWeight.bold, color: isIn ? AppColors.credit : AppColors.debit)),
                Text('Bal: ${m.balanceAfter}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
              ],
            ),
          ],
        );
      },
    );
  }

  void _confirmArchive(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive Product?'),
        content: Text('${product.name} will no longer be available for new sales. Historical records are preserved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(inventoryProvider.notifier).archiveProduct(product.id, archivedBy: 'You');
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Archive', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}