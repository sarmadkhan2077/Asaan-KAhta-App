import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import 'section_card.dart';

/// FR-DASH-003 – Customer Summary + FR-DASH-004 – Supplier Summary.
/// Shown side-by-side since both are the same "party" concept —
/// reduces vertical scroll length on the dashboard.
class CustomerSupplierSection extends StatelessWidget {
  final int totalCustomers;
  final int newCustomersThisMonth;
  final int customersWithOutstanding;
  final int totalSuppliers;
  final double outstandingSupplierPayments;
  final int activeSuppliers;
  final VoidCallback? onCustomerTap;
  final VoidCallback? onSupplierTap;

  const CustomerSupplierSection({
    super.key,
    required this.totalCustomers,
    required this.newCustomersThisMonth,
    required this.customersWithOutstanding,
    required this.totalSuppliers,
    required this.outstandingSupplierPayments,
    required this.activeSuppliers,
    this.onCustomerTap,
    this.onSupplierTap,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onCustomerTap,
            borderRadius: BorderRadius.circular(16),
            child: SectionCard(
              title: 'Customers',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$totalCustomers',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const Text('Total customers',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 10),
                  _miniRow(Icons.person_add_alt_1_rounded, '+$newCustomersThisMonth this month', AppColors.success),
                  _miniRow(Icons.warning_amber_rounded, '$customersWithOutstanding owe money', AppColors.warning),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: onSupplierTap,
            borderRadius: BorderRadius.circular(16),
            child: SectionCard(
              title: 'Suppliers',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$totalSuppliers',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const Text('Total suppliers',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 10),
                  _miniRow(Icons.check_circle_outline_rounded, '$activeSuppliers active', AppColors.success),
                  _miniRow(Icons.payments_outlined, 'Owe ${currency.format(outstandingSupplierPayments)}', AppColors.debit),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniRow(IconData icon, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}