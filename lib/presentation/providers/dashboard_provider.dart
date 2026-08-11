import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/dashboard/domain/dashboard_models.dart';

/// FR-DASH-017 – Role-Based Dashboard.
/// Controls which widget sections are visible for the logged-in role.
/// Owner/Manager see everything; other roles see a reduced set.
class DashboardRolePermissions {
  final bool showFinancialSummary;
  final bool showCustomerSupplier;
  final bool showInventory;
  final bool showSalesAnalytics;
  final bool showExpenseAnalytics;
  final bool showProfitLoss;
  final bool showCashFlow;
  final bool showQuickActions;
  final bool showBusinessHealth;

  const DashboardRolePermissions({
    this.showFinancialSummary = true,
    this.showCustomerSupplier = true,
    this.showInventory = true,
    this.showSalesAnalytics = true,
    this.showExpenseAnalytics = true,
    this.showProfitLoss = true,
    this.showCashFlow = true,
    this.showQuickActions = true,
    this.showBusinessHealth = true,
  });

  factory DashboardRolePermissions.forRole(String role) {
    switch (role) {
      case 'Cashier':
      // FR-DASH-017 example: Cashier -> Cash Summary + Recent Payments only
        return const DashboardRolePermissions(
          showCustomerSupplier: false,
          showInventory: false,
          showSalesAnalytics: false,
          showExpenseAnalytics: false,
          showProfitLoss: false,
          showBusinessHealth: false,
        );
      case 'Inventory Staff':
      // FR-DASH-017 example: Inventory Overview + Low Stock Alerts only
        return const DashboardRolePermissions(
          showFinancialSummary: false,
          showCustomerSupplier: false,
          showSalesAnalytics: false,
          showExpenseAnalytics: false,
          showProfitLoss: false,
          showCashFlow: false,
          showBusinessHealth: false,
        );
      case 'Accountant':
        return const DashboardRolePermissions(
          showInventory: false,
          showQuickActions: false,
        );
      case 'Sales Staff':
        return const DashboardRolePermissions(
          showCashFlow: false,
          showProfitLoss: false,
          showBusinessHealth: false,
        );
      case 'Viewer':
        return const DashboardRolePermissions(showQuickActions: false);
      default: // Business Owner / Manager
        return const DashboardRolePermissions();
    }
  }
}

class DashboardState {
  final DashboardData? data;
  final bool isLoading;
  final bool isRefreshing; // FR-DASH-018 pull-to-refresh spinner vs full loader
  final ChartPeriod chartPeriod; // FR-DASH-015
  final String selectedBusiness; // FR-DASH-022

  const DashboardState({
    this.data,
    this.isLoading = true,
    this.isRefreshing = false,
    this.chartPeriod = ChartPeriod.weekly,
    this.selectedBusiness = 'My Store',
  });

  DashboardState copyWith({
    DashboardData? data,
    bool? isLoading,
    bool? isRefreshing,
    ChartPeriod? chartPeriod,
    String? selectedBusiness,
  }) {
    return DashboardState(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      chartPeriod: chartPeriod ?? this.chartPeriod,
      selectedBusiness: selectedBusiness ?? this.selectedBusiness,
    );
  }
}

/// Loads and refreshes dashboard data. Frontend-only: generates mock
/// data instead of aggregating from Customer/Supplier/Inventory/Sales/
/// Cashbook modules the way FR-DASH-001..016 describe. Replace
/// `_loadMockData()` with real repository calls (Supabase + Hive cache
/// per FR-DASH-019) when the backend is wired up.
class DashboardNotifier extends StateNotifier<DashboardState> {
  DashboardNotifier() : super(const DashboardState()) {
    // Do not populate mock dashboard data — leave data null until real repo is wired.
    state = state.copyWith(isLoading: false);
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true);
    await Future.delayed(const Duration(milliseconds: 800));
    state = state.copyWith(isLoading: false, data: _buildMockData(state.selectedBusiness));
  }

  /// FR-DASH-018 – Pull to Refresh
  Future<void> refresh() async {
    state = state.copyWith(isRefreshing: true);
    await Future.delayed(const Duration(milliseconds: 900));
    state = state.copyWith(
      isRefreshing: false,
      data: _buildMockData(state.selectedBusiness),
    );
  }

  /// FR-DASH-015 – switch chart period (Daily/Weekly/Monthly/Yearly)
  void setChartPeriod(ChartPeriod period) {
    state = state.copyWith(chartPeriod: period);
  }

  /// FR-DASH-022 – Multi-Business Dashboard: switching refreshes all data
  Future<void> switchBusiness(String businessName) async {
    state = state.copyWith(selectedBusiness: businessName, isLoading: true);
    await Future.delayed(const Duration(milliseconds: 600));
    state = state.copyWith(isLoading: false, data: _buildMockData(businessName));
  }

  DashboardData _buildMockData(String businessName) {
    final now = DateTime.now();
    return DashboardData(
      businessName: businessName,
      userName: 'Ahmed Raza',
      userRole: 'Business Owner',
      lastSyncTime: now.subtract(const Duration(minutes: 3)),
      isOffline: false,
      financialSummary: [
        SummaryCardData(title: "Today's Sales", value: 45200, percentChange: 12.5, lastUpdated: now),
        SummaryCardData(title: "Today's Purchases", value: 18300, percentChange: -4.2, lastUpdated: now),
        SummaryCardData(title: "Today's Income", value: 26900, percentChange: 8.1, lastUpdated: now),
        SummaryCardData(title: "Today's Expenses", value: 6200, percentChange: 2.3, lastUpdated: now),
        SummaryCardData(title: 'Cash Balance', value: 132500, percentChange: 5.0, lastUpdated: now),
        SummaryCardData(title: 'Bank Balance', value: 890400, percentChange: 1.2, lastUpdated: now),
        SummaryCardData(title: 'Net Profit', value: 20700, percentChange: 15.6, lastUpdated: now),
        SummaryCardData(title: 'Outstanding Receivables', value: 54000, percentChange: -3.1, lastUpdated: now),
        SummaryCardData(title: 'Outstanding Payables', value: 21500, percentChange: 6.7, lastUpdated: now),
      ],
      totalCustomers: 128,
      newCustomersThisMonth: 14,
      customersWithOutstanding: 22,
      totalSuppliers: 34,
      outstandingSupplierPayments: 21500,
      activeSuppliers: 19,
      totalProducts: 342,
      availableStock: 5210,
      lowStockCount: 8,
      outOfStockCount: 3,
      inventoryValue: 1245000,
      recentTransactions: [
        TransactionData(id: 'TXN-1042', partyName: 'Bilal Traders', type: 'Sale', amount: 12500, status: 'Paid', dateTime: now.subtract(const Duration(minutes: 20))),
        TransactionData(id: 'TXN-1041', partyName: 'Noor Suppliers', type: 'Purchase', amount: 8200, status: 'Pending', dateTime: now.subtract(const Duration(hours: 1))),
        TransactionData(id: 'TXN-1040', partyName: 'Sana Fabrics', type: 'Payment', amount: 5000, status: 'Paid', dateTime: now.subtract(const Duration(hours: 3))),
        TransactionData(id: 'TXN-1039', partyName: 'Office Rent', type: 'Expense', amount: 15000, status: 'Paid', dateTime: now.subtract(const Duration(hours: 5))),
        TransactionData(id: 'TXN-1038', partyName: 'Kamran Store', type: 'Sale', amount: 3400, status: 'Overdue', dateTime: now.subtract(const Duration(days: 1))),
      ],
      salesTrend: const [
        ChartPoint('Mon', 22000), ChartPoint('Tue', 31000), ChartPoint('Wed', 18000),
        ChartPoint('Thu', 42000), ChartPoint('Fri', 39000), ChartPoint('Sat', 51000),
        ChartPoint('Sun', 45200),
      ],
      expenseBreakdown: const [
        ExpenseCategory('Rent', 15000, 0.1),
        ExpenseCategory('Utilities', 6200, 0.3),
        ExpenseCategory('Salaries', 42000, 0.5),
        ExpenseCategory('Transport', 4800, 0.7),
        ExpenseCategory('Misc', 3100, 0.9),
      ],
      grossIncome: 145200,
      totalExpenses: 71100,
      netProfit: 74100,
      cashInflow: 89200,
      cashOutflow: 34500,
      currentCashBalance: 132500,
      pendingPayments: [
        PendingPayment(partyName: 'Bilal Traders', amount: 12500, dueDate: now.add(const Duration(days: 2)), isReceivable: true),
        PendingPayment(partyName: 'Kamran Store', amount: 3400, dueDate: now.subtract(const Duration(days: 1)), isReceivable: true),
        PendingPayment(partyName: 'Noor Suppliers', amount: 8200, dueDate: now.add(const Duration(days: 5)), isReceivable: false),
      ],
      lowStockItems: const [
        LowStockItem(productName: 'Cotton Fabric - White', currentStock: 4, minStock: 20),
        LowStockItem(productName: 'Zipper 7-inch', currentStock: 12, minStock: 50),
        LowStockItem(productName: 'Thread Roll - Black', currentStock: 2, minStock: 15),
      ],
      notifications: [
        DashboardNotification(message: '3 products are running low on stock', type: 'stock', time: now.subtract(const Duration(minutes: 30))),
        DashboardNotification(message: 'Payment of Rs. 12,500 is due from Bilal Traders', type: 'payment', time: now.subtract(const Duration(hours: 2))),
        DashboardNotification(message: 'New staff invitation accepted by Ali Hassan', type: 'invitation', time: now.subtract(const Duration(hours: 6))),
        DashboardNotification(message: 'Monthly backup completed successfully', type: 'system', time: now.subtract(const Duration(hours: 10))),
      ],
      healthStatus: HealthStatus.good,
    );
  }
}

final dashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier();
});

/// Derived provider: exposes just the role permissions for the current
/// dashboard data, so widgets can `ref.watch` this instead of recomputing
/// the switch-statement themselves.
final dashboardPermissionsProvider = Provider<DashboardRolePermissions>((ref) {
  final role = ref.watch(dashboardProvider).data?.userRole ?? 'Business Owner';
  return DashboardRolePermissions.forRole(role);
});