import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/notifications/notification models.dart';
import '../providers/notification_provider.dart';

/// FR-NOT-012 – Notification Center (this screen)
/// FR-NOT-013 – Category filter chips
/// FR-NOT-014 – Priority shown as a colored dot
/// FR-NOT-016 – Tap to act (navigate), swipe to dismiss
class NotificationCenterScreen extends ConsumerWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationProvider);
    final notifier = ref.read(notificationProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadCount > 0)
            TextButton(onPressed: notifier.markAllAsRead, child: const Text('Mark all read')),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search notifications…',
                prefixIcon: const Icon(Icons.search),
                filled: true, fillColor: AppColors.surface,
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
                _categoryChip(ref, 'All', null),
                ...NotificationCategory.values.map((c) => _categoryChip(ref, c.label, c)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildList(context, ref, state)),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, WidgetRef ref, NotificationState state) {
    final notifications = state.visibleNotifications;
    if (notifications.isEmpty) {
      return const Center(child: Text('No notifications', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      itemCount: notifications.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final n = notifications[index];
        return Dismissible(
          key: ValueKey(n.id),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => ref.read(notificationProvider.notifier).dismiss(n.id),
          background: Container(
            decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
          ),
          child: InkWell(
            onTap: () {
              ref.read(notificationProvider.notifier).markAsRead(n.id);
              if (n.actionRoute != null) context.push(n.actionRoute!);
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: n.isRead ? AppColors.surface : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 5), decoration: BoxDecoration(color: _priorityColor(n.priority), shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title, style: TextStyle(fontSize: 13.5, fontWeight: n.isRead ? FontWeight.w600 : FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(n.message, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(_timeAgo(n.time), style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _categoryChip(WidgetRef ref, String label, NotificationCategory? category) {
    final current = ref.watch(notificationProvider).filterCategory;
    final selected = current == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => ref.read(notificationProvider.notifier).setFilterCategory(category),
      ),
    );
  }

  Color _priorityColor(NotificationPriority p) {
    switch (p) {
      case NotificationPriority.critical:
        return AppColors.error;
      case NotificationPriority.high:
        return AppColors.warning;
      case NotificationPriority.normal:
        return AppColors.primary;
      case NotificationPriority.low:
        return AppColors.textSecondary;
    }
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('d MMM').format(time);
  }
}