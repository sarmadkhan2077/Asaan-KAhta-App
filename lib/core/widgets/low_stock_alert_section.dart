import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-012 – Low Stock Alerts: Product Name, Current Stock,
/// Minimum Stock, Reorder Button.
class LowStockAlertsSection extends StatelessWidget {
  final List<LowStockItem> items;
  final ValueChanged<LowStockItem> onReorder;

  const LowStockAlertsSection({
    super.key,
    required this.items,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return SectionCard(
      title: 'Low Stock Alerts',
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.productName,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      Text(
                        '${item.currentStock} left · min ${item.minStock}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 92,
                  height: 34,
                  child: CustomButton(
                    label: 'Reorder',
                    onPressed: () => onReorder(item),
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}