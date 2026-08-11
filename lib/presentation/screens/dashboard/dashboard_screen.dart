import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../feature/dashboard/domain/dashboard_models.dart';
import '../../providers/dashboard_provider.dart';
import '../../../../core/widgets/dashboard_app_bar.dart';
import '../../../../core/widgets/financial_summary_section.dart';
import '../../../../core/widgets/customer_supplier_section.dart';
import '../../../../core/widgets/inventory_summary_section.dart';
import '../../../../core/widgets/recent_transaction_section.dart';
import '../../../../core/widgets/sales_analytics_chart.dart';
import '../../../../core/widgets/expense_analytics_chart.dart';
import '../../../../core/widgets/profit_loss_section.dart';
import '../../../../core/widgets/cash_flow_section.dart';
import '../../../../core/widgets/pending_payment_section.dart';
import '../../../../core/widgets/low_stock_alert_section.dart';
import '../../../../core/widgets/notification_section.dart';
import '../../../../core/widgets/quick_action_section.dart';
import '../../../../core/widgets/business_health_section.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_provider.dart';
import '../business_switcher_screen.dart';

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
    // FR-BUS-015: business name shown in the header comes from the
    // real Business Management module now, not the dashboard's own mock.
    final currentBusinessName = ref.watch(businessProvider).currentBusiness?.name;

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
                businessName: currentBusinessName ?? data.businessName,
                userName: data.userName,
                userRole: data.userRole,
                isOffline: data.isOffline,
                lastSyncTime: data.lastSyncTime,
                onSearch: (query) {
                  // FR-DASH-021 – Global Search (wire to a search results
                  // screen once Customer/Supplier/Product modules exist)
                },
                onSwitchBusiness: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BusinessSwitcherScreen()),
                ),
                onLogout: () => ref.read(authProvider.notifier).logout(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (permissions.showQuickActions) ...[
                    QuickActionsSection(onAction: (action) => _handleQuickAction(context, action)),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showFinancialSummary) ...[
                    FinancialSummarySection(cards: data.financialSummary),
                    const SizedBox(height: 16),
                  ],

                  if (data.lowStockItems.isNotEmpty) ...[
                    LowStockAlertsSection(
                      items: data.lowStockItems,
                      onReorder: (item) => context.push('/inventory'),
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
                      onCustomerTap: () => context.push('/customers'),
                      onSupplierTap: () => context.push('/suppliers'),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (permissions.showInventory) ...[
                    InkWell(
                      onTap: () => context.push('/inventory'),
                      borderRadius: BorderRadius.circular(16),
                      child: InventorySummarySection(
                        totalProducts: data.totalProducts,
                        availableStock: data.availableStock,
                        lowStockCount: data.lowStockCount,
                        outOfStockCount: data.outOfStockCount,
                        inventoryValue: data.inventoryValue,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  RecentTransactionsSection(
                    transactions: data.recentTransactions,
                    onTransactionTap: (t) => context.push('/khata'),
                    onSeeAll: () => context.push('/khata'),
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
                    InkWell(
                      onTap: () => context.push('/cashbook'),
                      borderRadius: BorderRadius.circular(16),
                      child: CashFlowSection(
                        cashInflow: data.cashInflow,
                        cashOutflow: data.cashOutflow,
                        currentBalance: data.currentCashBalance,
                      ),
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

  void _handleQuickAction(BuildContext context, String action) {
    switch (action) {
      case 'Add Customer':
        context.push('/customers');
        break;
      case 'Add Supplier':
        context.push('/suppliers');
        break;
      case 'Add Product':
        context.push('/inventory');
        break;
      case 'Record Sale':
      case 'Create Invoice':
        context.push('/sales');
        break;
      case 'Record Purchase':
        context.push('/purchases');
        break;
      case 'Record Payment':
        context.push('/khata');
        break;
      case 'Record Expense':
        context.push('/cashbook');
        break;
      default:
        _showSnack(context, '$action screen coming in a later module');
    }
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}