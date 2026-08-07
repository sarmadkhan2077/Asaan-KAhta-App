import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Renders Active / Inactive / Blocked (FR-CUST-017, FR-SUP status)
/// as a small colored pill. Shared because Customer, Supplier, and
/// later Staff/Inventory modules all use the same three-state pattern.
class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Color _colorFor(String status) {
    switch (status) {
      case 'Active':
        return AppColors.statusActive;
      case 'Blocked':
        return AppColors.statusBlocked;
      default:
        return AppColors.statusInactive;
    }
  }
}