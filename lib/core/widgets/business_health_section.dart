import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-016 – Business Health Indicator.
/// Score is calculated upstream (repository/provider layer, based on
/// Sales Growth, Profitability, Outstanding Receivables, Inventory
/// Turnover, Cash Flow) and arrives here as a simple enum to render.
class BusinessHealthSection extends StatelessWidget {
  final HealthStatus status;
  const BusinessHealthSection({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = _presentation(status);

    return SectionCard(
      title: 'Business Health',
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
                const Text(
                  'Based on sales growth, profitability, receivables, inventory turnover & cash flow',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (String, Color, IconData) _presentation(HealthStatus status) {
    switch (status) {
      case HealthStatus.excellent:
        return ('Excellent', AppColors.success, Icons.trending_up_rounded);
      case HealthStatus.good:
        return ('Good', const Color(0xFF66BB6A), Icons.thumb_up_alt_outlined);
      case HealthStatus.average:
        return ('Average', AppColors.warning, Icons.trending_flat_rounded);
      case HealthStatus.needsAttention:
        return ('Needs Attention', AppColors.error, Icons.trending_down_rounded);
    }
  }
}