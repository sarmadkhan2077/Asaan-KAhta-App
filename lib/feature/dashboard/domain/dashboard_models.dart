/// Domain models for the Dashboard Module (SRS 2.3).
/// These are plain Dart data classes — no backend logic — used to
/// shape the mock data the provider exposes, and the real shape the
/// UI expects once Supabase queries replace the mock generator.

/// FR-DASH-002 – one Financial Summary Card
class SummaryCardData {
  final String title;
  final double value;
  final double percentChange; // positive = up, negative = down
  final DateTime lastUpdated;
  final bool isCurrency;

  const SummaryCardData({
    required this.title,
    required this.value,
    required this.percentChange,
    required this.lastUpdated,
    this.isCurrency = true,
  });
}

/// FR-DASH-006 – Recent Transactions
class TransactionData {
  final String id;
  final String partyName; // Customer or Supplier name
  final String type; // Sale, Purchase, Payment, Expense
  final double amount;
  final String status; // Paid, Pending, Overdue
  final DateTime dateTime;

  const TransactionData({
    required this.id,
    required this.partyName,
    required this.type,
    required this.amount,
    required this.status,
    required this.dateTime,
  });
}

/// FR-DASH-007 / FR-DASH-015 – a single point on a trend chart
class ChartPoint {
  final String label; // e.g. "Mon", "Week 1", "Jan"
  final double value;
  const ChartPoint(this.label, this.value);
}

/// FR-DASH-008 – Expense Breakdown (category-wise, for pie chart)
class ExpenseCategory {
  final String name;
  final double amount;
  final double colorSeed; // 0.0-1.0 used to derive a chart color
  const ExpenseCategory(this.name, this.amount, this.colorSeed);
}

/// FR-DASH-011 – Pending Payments Widget
class PendingPayment {
  final String partyName;
  final double amount;
  final DateTime dueDate;
  final bool isReceivable; // true = customer owes us, false = we owe supplier
  const PendingPayment({
    required this.partyName,
    required this.amount,
    required this.dueDate,
    required this.isReceivable,
  });
}

/// FR-DASH-012 – Low Stock Alerts
class LowStockItem {
  final String productName;
  final int currentStock;
  final int minStock;
  const LowStockItem({
    required this.productName,
    required this.currentStock,
    required this.minStock,
  });
}

/// FR-DASH-013 – Notifications Widget
class DashboardNotification {
  final String message;
  final String type; // payment, stock, system, invitation, approval
  final DateTime time;
  const DashboardNotification({
    required this.message,
    required this.type,
    required this.time,
  });
}

/// FR-DASH-016 – Business Health Indicator
enum HealthStatus { excellent, good, average, needsAttention }

/// FR-DASH-020 – which period is selected for trend charts (FR-DASH-015)
enum ChartPeriod { daily, weekly, monthly, yearly }

/// Root aggregate object the Dashboard screen consumes.
/// One object = one API/Hive read in the real backend, instead of
/// the UI making 10 separate calls.
class DashboardData {
  final String businessName;
  final String userName;
  final String userRole;
  final DateTime lastSyncTime;
  final bool isOffline; // FR-DASH-019

  final List<SummaryCardData> financialSummary; // FR-DASH-002

  final int totalCustomers; // FR-DASH-003
  final int newCustomersThisMonth;
  final int customersWithOutstanding;

  final int totalSuppliers; // FR-DASH-004
  final double outstandingSupplierPayments;
  final int activeSuppliers;

  final int totalProducts; // FR-DASH-005
  final int availableStock;
  final int lowStockCount;
  final int outOfStockCount;
  final double inventoryValue;

  final List<TransactionData> recentTransactions; // FR-DASH-006
  final List<ChartPoint> salesTrend; // FR-DASH-007
  final List<ExpenseCategory> expenseBreakdown; // FR-DASH-008

  final double grossIncome; // FR-DASH-009
  final double totalExpenses;
  final double netProfit;

  final double cashInflow; // FR-DASH-010
  final double cashOutflow;
  final double currentCashBalance;

  final List<PendingPayment> pendingPayments; // FR-DASH-011
  final List<LowStockItem> lowStockItems; // FR-DASH-012
  final List<DashboardNotification> notifications; // FR-DASH-013
  final HealthStatus healthStatus; // FR-DASH-016

  const DashboardData({
    required this.businessName,
    required this.userName,
    required this.userRole,
    required this.lastSyncTime,
    this.isOffline = false,
    required this.financialSummary,
    required this.totalCustomers,
    required this.newCustomersThisMonth,
    required this.customersWithOutstanding,
    required this.totalSuppliers,
    required this.outstandingSupplierPayments,
    required this.activeSuppliers,
    required this.totalProducts,
    required this.availableStock,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.inventoryValue,
    required this.recentTransactions,
    required this.salesTrend,
    required this.expenseBreakdown,
    required this.grossIncome,
    required this.totalExpenses,
    required this.netProfit,
    required this.cashInflow,
    required this.cashOutflow,
    required this.currentCashBalance,
    required this.pendingPayments,
    required this.lowStockItems,
    required this.notifications,
    required this.healthStatus,
  });

  double get profitMargin => grossIncome == 0 ? 0 : (netProfit / grossIncome) * 100;
}