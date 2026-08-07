import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// FR-DASH-014 – Quick Actions: shortcut buttons for the 8 most common
/// tasks (Add Customer, Add Supplier, Add Product, Record Sale, Record
/// Purchase, Record Expense, Record Payment, Create Invoice).
/// Kept as a horizontally scrollable row of icon-chips rather than a
/// grid, since it sits right below the header and should stay compact.
class QuickActionsSection extends StatelessWidget {
  final void Function(String action) onAction;
  const QuickActionsSection({super.key, required this.onAction});

  static const _actions = [
    ('Add Customer', Icons.person_add_alt_1_rounded),
    ('Add Supplier', Icons.local_shipping_outlined),
    ('Add Product', Icons.add_box_outlined),
    ('Record Sale', Icons.point_of_sale_rounded),
    ('Record Purchase', Icons.shopping_bag_outlined),
    ('Record Expense', Icons.receipt_long_outlined),
    ('Record Payment', Icons.payments_outlined),
    ('Create Invoice', Icons.description_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final (label, icon) = _actions[index];
          return InkWell(
            onTap: () => onAction(label),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 76,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: AppColors.primary, size: 22),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}