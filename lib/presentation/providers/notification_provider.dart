import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/notifications/notification_models.dart';
import '../../../presentation/providers/inventory_provider.dart';
import '../../../presentation/providers/customer_provider.dart';

class NotificationState {
  final List<AppNotification> notifications;
  final NotificationPreferences preferences;
  final String searchQuery; // FR-NOT-017
  final NotificationCategory? filterCategory;

  const NotificationState({this.notifications = const [], this.preferences = const NotificationPreferences(), this.searchQuery = '', this.filterCategory});

  NotificationState copyWith({List<AppNotification>? notifications, NotificationPreferences? preferences, String? searchQuery, NotificationCategory? filterCategory, bool clearFilter = false}) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      preferences: preferences ?? this.preferences,
      searchQuery: searchQuery ?? this.searchQuery,
      filterCategory: clearFilter ? null : (filterCategory ?? this.filterCategory),
    );
  }

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  List<AppNotification> get visibleNotifications {
    var list = [...notifications]..sort((a, b) => b.time.compareTo(a.time));
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((n) => n.title.toLowerCase().contains(q) || n.message.toLowerCase().contains(q)).toList();
    }
    if (filterCategory != null) list = list.where((n) => n.category == filterCategory).toList();
    return list;
  }
}

/// FR-NOT-012 – Notification Center engine.
/// FR-NOT-006/007 (Low Stock / Out of Stock) and FR-NOT-004 (Customer
/// Payment Reminder) are DERIVED live from Inventory and Customer
/// state via `ref.watch` inside `_syncGeneratedAlerts` — rather than
/// being separately created events, they're regenerated automatically
/// whenever stock or balances change (FR-NOT-020: Real-Time
/// Notifications), which also means they can never go stale.
class NotificationNotifier extends StateNotifier<NotificationState> {
  final Ref ref;
  NotificationNotifier(this.ref) : super(const NotificationState()) {
    // Start empty; generated alerts will be synced from providers.
    ref.listen(inventoryProvider, (_, __) => _syncGeneratedAlerts());
    ref.listen(customerProvider, (_, __) => _syncGeneratedAlerts());
  }

  void _loadMockData() {
    final now = DateTime.now();
    state = state.copyWith(notifications: [
      AppNotification(id: 'N1', title: 'Daily Summary', message: "Today's sales: Rs. 45,200 · 12 transactions", category: NotificationCategory.summary, time: now.subtract(const Duration(hours: 9))),
      AppNotification(id: 'N2', title: 'New staff invitation accepted', message: 'Usman Tariq joined as Sales Staff', category: NotificationCategory.staff, time: now.subtract(const Duration(hours: 6))),
      AppNotification(id: 'N3', title: 'Backup completed', message: 'Monthly cloud backup finished successfully', category: NotificationCategory.system, time: now.subtract(const Duration(hours: 12))),
    ]);
    _syncGeneratedAlerts();
  }

  /// FR-NOT-006/007/004 – regenerate live alerts without duplicating
  /// ones already shown (matched by a deterministic id per source item).
  void _syncGeneratedAlerts() {
    final generated = <AppNotification>[];
    final now = DateTime.now();

    if (state.preferences.stockAlerts) {
      for (final p in ref.read(inventoryProvider).lowStockProducts) {
        generated.add(AppNotification(
          id: 'stock-${p.id}', title: p.isOutOfStock ? 'Out of Stock' : 'Low Stock Alert',
          message: '${p.name} — ${p.currentStock} ${p.unit} remaining (min ${p.minStockLevel})',
          category: NotificationCategory.stock, priority: p.isOutOfStock ? NotificationPriority.critical : NotificationPriority.high,
          time: now, actionRoute: '/inventory',
        ));
      }
    }
    if (state.preferences.paymentReminders) {
      for (final c in ref.read(customerProvider).customers.where((c) => c.currentBalance > 0)) {
        generated.add(AppNotification(
          id: 'payment-${c.id}', title: 'Payment Reminder', message: '${c.name} owes Rs. ${c.currentBalance.toStringAsFixed(0)}',
          category: NotificationCategory.payment, priority: NotificationPriority.normal, time: now, actionRoute: '/customers',
        ));
      }
    }

    // Merge: keep manually-created ones (not stock-/payment- prefixed),
    // replace the generated set entirely each sync so resolved items disappear.
    final manual = state.notifications.where((n) => !n.id.startsWith('stock-') && !n.id.startsWith('payment-')).toList();
    state = state.copyWith(notifications: [...manual, ...generated]);
  }

  void markAsRead(String id) {
    state = state.copyWith(notifications: [for (final n in state.notifications) if (n.id == id) n.copyWith(isRead: true) else n]);
  }

  void markAllAsRead() {
    state = state.copyWith(notifications: [for (final n in state.notifications) n.copyWith(isRead: true)]);
  }

  /// FR-NOT-016 – dismiss / delete
  void dismiss(String id) {
    state = state.copyWith(notifications: state.notifications.where((n) => n.id != id).toList());
  }

  /// FR-NOT-023 – Automatic Cleanup (older than 30 days)
  void clearOld() {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    state = state.copyWith(notifications: state.notifications.where((n) => n.time.isAfter(cutoff)).toList());
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void setFilterCategory(NotificationCategory? category) => category == null ? state = state.copyWith(clearFilter: true) : state = state.copyWith(filterCategory: category);

  /// FR-NOT-015 – Notification Preferences
  void updatePreferences(NotificationPreferences prefs) {
    state = state.copyWith(preferences: prefs);
    _syncGeneratedAlerts();
  }
}

final notificationProvider = StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  return NotificationNotifier(ref);
});