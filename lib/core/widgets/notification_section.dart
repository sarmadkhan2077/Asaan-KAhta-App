import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';
import 'section_card.dart';

/// FR-DASH-013 – Notifications Widget: payment reminders, low stock
/// alerts, system notifications, new staff invitations, pending approvals.
class NotificationsSection extends StatelessWidget {
  final List<DashboardNotification> notifications;
  const NotificationsSection({super.key, required this.notifications});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Notifications',
      child: Column(
        children: notifications.map((n) {
          final style = _styleFor(n.type);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: style.$2.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.$1, size: 14, color: style.$2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.message, style: const TextStyle(fontSize: 12.5)),
                      Text(_timeAgo(n.time),
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  (IconData, Color) _styleFor(String type) {
    switch (type) {
      case 'payment':
        return (Icons.payments_outlined, AppColors.warning);
      case 'stock':
        return (Icons.inventory_2_outlined, AppColors.error);
      case 'invitation':
        return (Icons.person_add_alt_1_rounded, AppColors.info);
      case 'system':
        return (Icons.settings_outlined, AppColors.textSecondary);
      default:
        return (Icons.notifications_outlined, AppColors.primary);
    }
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('d MMM').format(time);
  }
}