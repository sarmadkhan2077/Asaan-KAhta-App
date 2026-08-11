/// FR-NOT-013 – Notification Categories
enum NotificationCategory { payment, stock, expense, system, staff, summary }

extension NotificationCategoryX on NotificationCategory {
  String get label => switch (this) {
    NotificationCategory.payment => 'Payments',
    NotificationCategory.stock => 'Stock',
    NotificationCategory.expense => 'Expenses',
    NotificationCategory.system => 'System',
    NotificationCategory.staff => 'Staff',
    NotificationCategory.summary => 'Summaries',
  };
}

/// FR-NOT-014 – Notification Priority
enum NotificationPriority { low, normal, high, critical }

extension NotificationPriorityX on NotificationPriority {
  String get label => switch (this) {
    NotificationPriority.low => 'Low',
    NotificationPriority.normal => 'Normal',
    NotificationPriority.high => 'High',
    NotificationPriority.critical => 'Critical',
  };
}

/// FR-NOT-001 – an in-app notification.
class AppNotification {
  final String id;
  final String title;
  final String message;
  final NotificationCategory category;
  final NotificationPriority priority;
  final bool isRead;
  final DateTime time;
  final String? actionRoute; // FR-NOT-016 – tapping navigates somewhere

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    this.priority = NotificationPriority.normal,
    this.isRead = false,
    required this.time,
    this.actionRoute,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(id: id, title: title, message: message, category: category, priority: priority, isRead: isRead ?? this.isRead, time: time, actionRoute: actionRoute);
  }
}

/// FR-NOT-015 – per-category on/off preferences.
class NotificationPreferences {
  final bool paymentReminders;
  final bool stockAlerts;
  final bool expenseReminders;
  final bool dailySummary;
  final bool systemNotifications;

  const NotificationPreferences({
    this.paymentReminders = true,
    this.stockAlerts = true,
    this.expenseReminders = true,
    this.dailySummary = true,
    this.systemNotifications = true,
  });

  NotificationPreferences copyWith({bool? paymentReminders, bool? stockAlerts, bool? expenseReminders, bool? dailySummary, bool? systemNotifications}) {
    return NotificationPreferences(
      paymentReminders: paymentReminders ?? this.paymentReminders,
      stockAlerts: stockAlerts ?? this.stockAlerts,
      expenseReminders: expenseReminders ?? this.expenseReminders,
      dailySummary: dailySummary ?? this.dailySummary,
      systemNotifications: systemNotifications ?? this.systemNotifications,
    );
  }
}