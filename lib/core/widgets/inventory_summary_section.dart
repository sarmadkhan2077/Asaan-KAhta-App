import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import 'section_card.dart';

/// FR-DASH-005 – Inventory Summary: Total Products, Available Stock,
/// Low Stock Items, Out-of-Stock Products, Inventory Value.
class InventorySummarySection extends StatelessWidget {
  final int totalProducts;
  final int availableStock;
  final int lowStockCount;
  final int outOfStockCount;
  final double inventoryValue;

  const InventorySummarySection({
    super.key,
    required this.totalProducts,
    required this.availableStock,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.inventoryValue,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return SectionCard(
      title: 'Inventory',
      trailing: Text(
        currency.format(inventoryValue),
        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
      ),
      child: Row(
        children: [
          _stat('Products', '$totalProducts', AppColors.textPrimary),
          _divider(),
          _stat('In Stock', '$availableStock', AppColors.success),
          _divider(),
          _stat('Low Stock', '$lowStockCount', AppColors.warning),
          _divider(),
          _stat('Out of Stock', '$outOfStockCount', AppColors.error),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 32, color: AppColors.border);
}