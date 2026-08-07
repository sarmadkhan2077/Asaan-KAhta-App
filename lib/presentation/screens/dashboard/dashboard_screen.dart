import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/dashboard_models.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_app_bar.dart';
import '../widgets/financial_summary_section.dart';
import '../widgets/customer_supplier_section.dart';
import '../widgets/inventory_summary_section.dart';
import '../widgets/recent_transactions_section.dart';
import '../widgets/sales_analytics_chart.dart';
import '../widgets/expense_analytics_chart.dart';
import '../widgets/profit_loss_section.dart';
import '../widgets/cash_flow_section.dart';
import '../widgets/pending_payments_section.dart';
import '../widgets/low_stock_alerts_section.dart';
import '../widgets/notifications_section.dart';
import '../widgets/quick_actions_section.dart';
import '../widgets/business_health_section.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// The central home screen of the app (SRS 2.3 – Dashboard Module).
/// Assembles every FR-DASH-xxx widget, applies role-based visibility
/// (FR-DASH-017 via [dashboardPermissionsProvider]), and supports
/// pull-to-refresh (FR-DASH-018).
///
/// Layout order was chosen deliberately for viva: most time-sensitive /
/// actionable info (search, quick actions, financial summary, alerts)
/// sits above the fold; analytical/trend content (charts, health score)
/// follows below.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final permissions = ref.watch(dashboardPermissionsProvider);
    final notifier = ref.read(dashboardProvider.notifier);
    final data = state.data;

    if (state.isLoading || data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        // FR-DASH-018 – Pull to Refresh
        onRefresh: notifier.refresh,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: DashboardHeader(
                businessName: data.businessName,
                userName: data.userName,
                userRole: data.userRole,
                isOffline: data.isOffline,
                lastSyncTime: data.lastSyncTime,
                onSearch: (query) {
                  // FR-DASH-021 – Global Search (wire to a search results
                  // screen once Customer/Supplier/Product modules exist)
                },
                onSwitchBusiness: () => _showBusinessSwitcher(context, ref),
                onLogout: () => ref.read(authProvider.notifier).logout(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (permissions.showQuickActions) ...[
                    QuickActionsSection(onAction: (action) => _showSnack(context, action)),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showFinancialSummary) ...[
                    FinancialSummarySection(cards: data.financialSummary),
                    const SizedBox(height: 16),
                  ],

                  if (data.lowStockItems.isNotEmpty) ...[
                    LowStockAlertsSection(
                      items: data.lowStockItems,
                      onReorder: (item) => _showSnack(context, 'Reorder ${item.productName}'),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (data.pendingPayments.isNotEmpty) ...[
                    PendingPaymentsSection(
                      payments: data.pendingPayments,
                      onPaymentTap: (p) => _showSnack(context, 'Open ledger: ${p.partyName}'),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showCustomerSupplier) ...[
                    CustomerSupplierSection(
                      totalCustomers: data.totalCustomers,
                      newCustomersThisMonth: data.newCustomersThisMonth,
                      customersWithOutstanding: data.customersWithOutstanding,
                      totalSuppliers: data.totalSuppliers,
                      outstandingSupplierPayments: data.outstandingSupplierPayments,
                      activeSuppliers: data.activeSuppliers,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showInventory) ...[
                    InventorySummarySection(
                      totalProducts: data.totalProducts,
                      availableStock: data.availableStock,
                      lowStockCount: data.lowStockCount,
                      outOfStockCount: data.outOfStockCount,
                      inventoryValue: data.inventoryValue,
                    ),
                    const SizedBox(height: 16),
                  ],

                  RecentTransactionsSection(
                    transactions: data.recentTransactions,
                    onTransactionTap: (t) => _showSnack(context, 'Open ${t.id}'),
                    onSeeAll: () => _showSnack(context, 'Navigate to full transaction list'),
                  ),
                  const SizedBox(height: 16),

                  if (permissions.showSalesAnalytics) ...[
                    SalesAnalyticsChart(
                      points: data.salesTrend,
                      selectedPeriod: state.chartPeriod,
                      onPeriodChanged: notifier.setChartPeriod,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showExpenseAnalytics) ...[
                    ExpenseAnalyticsChart(categories: data.expenseBreakdown),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showProfitLoss) ...[
                    ProfitLossSection(
                      grossIncome: data.grossIncome,
                      totalExpenses: data.totalExpenses,
                      netProfit: data.netProfit,
                      profitMargin: data.profitMargin,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showCashFlow) ...[
                    CashFlowSection(
                      cashInflow: data.cashInflow,
                      cashOutflow: data.cashOutflow,
                      currentBalance: data.currentCashBalance,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showBusinessHealth) ...[
                    BusinessHealthSection(status: data.healthStatus),
                    const SizedBox(height: 16),
                  ],

                  NotificationsSection(notifications: data.notifications),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// FR-DASH-022 – Multi-Business Dashboard switcher
  void _showBusinessSwitcher(BuildContext context, WidgetRef ref) {
    const businesses = ['My Store', 'Downtown Branch', 'Warehouse Unit'];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Switch Business', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ...businesses.map((b) => ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(b),
              onTap: () {
                Navigator.pop(context);
                ref.read(dashboardProvider.notifier).switchBusiness(b);
              },
            )),
          ],
        ),
      ),
    );
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}