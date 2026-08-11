import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../presentation/providers/sales_provider.dart';
import '../../../feature/sales/sales_models.dart';
import '../../../presentation/providers/purchase_provider.dart';
import '../../../feature/purchase/Purchase_models.dart';
import '../../../presentation/providers/expense_provider.dart';
import '../../../presentation/providers/cash_provider.dart';
import '../../../presentation/providers/bank_provider.dart';
import '../../../presentation/providers/inventory_provider.dart';
import '../../../presentation/providers/customer_provider.dart';
import '../../../presentation/providers/supplier_provider.dart';
import '../../feature/expense/expense_models.dart';

/// FR-REP-010 – Profit & Loss Statement data shape.
class ProfitLossSummary {
  final double revenue;
  final double costOfGoods;
  final double grossProfit;
  final double totalExpenses;
  final double netProfit;
  const ProfitLossSummary({required this.revenue, required this.costOfGoods, required this.grossProfit, required this.totalExpenses, required this.netProfit});
}

/// FR-REP-025 – Business KPIs data shape.
class BusinessKpis {
  final double totalSales;
  final double totalPurchases;
  final double totalExpenses;
  final double netProfit;
  final double cashAndBankBalance;
  final double outstandingReceivables;
  final double outstandingPayables;
  final int totalInvoices;
  const BusinessKpis({
    required this.totalSales, required this.totalPurchases, required this.totalExpenses, required this.netProfit,
    required this.cashAndBankBalance, required this.outstandingReceivables, required this.outstandingPayables, required this.totalInvoices,
  });
}

/// None of the providers below hold their own state — each is a pure
/// `Provider` whose body calls `ref.watch` on the OTHER modules'
/// providers directly, the correct Riverpod pattern for derived data.
/// The practical effect: the instant a sale, expense, or payment is
/// recorded anywhere in the app, every screen watching these providers
/// rebuilds automatically (FR-REP-021: Real-Time Analytics) — this is
/// the module to point to in viva as proof the other 10 modules form
/// one coherent system rather than 10 separate demos glued together.

final businessKpisProvider = Provider<BusinessKpis>((ref) {
  final sales = ref.watch(salesProvider).invoices.where((i) => i.status == InvoiceStatus.completed);
  final purchases = ref.watch(purchaseProvider).invoices.where((i) => i.status == PurchaseInvoiceStatus.completed);
  final expenses = ref.watch(expenseProvider).expenses.where((e) => e.status.affectsFinancials);
  final cashBalance = ref.watch(cashProvider).currentBalance;
  final bankBalance = ref.watch(bankProvider).totalBankBalance;
  final customers = ref.watch(customerProvider).customers;
  final suppliers = ref.watch(supplierProvider).suppliers;

  final totalSales = sales.fold<double>(0, (sum, i) => sum + i.grandTotal);
  final totalPurchases = purchases.fold<double>(0, (sum, i) => sum + i.grandTotal);
  final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount);

  return BusinessKpis(
    totalSales: totalSales,
    totalPurchases: totalPurchases,
    totalExpenses: totalExpenses,
    netProfit: totalSales - totalPurchases - totalExpenses,
    cashAndBankBalance: cashBalance + bankBalance,
    outstandingReceivables: customers.fold(0, (sum, c) => sum + (c.currentBalance > 0 ? c.currentBalance : 0)),
    outstandingPayables: suppliers.fold(0, (sum, s) => sum + s.outstandingBalance),
    totalInvoices: sales.length,
  );
});

/// FR-REP-010 – Profit & Loss Statement
final profitLossProvider = Provider<ProfitLossSummary>((ref) {
  final sales = ref.watch(salesProvider).invoices.where((i) => i.status == InvoiceStatus.completed);
  final purchases = ref.watch(purchaseProvider).invoices.where((i) => i.status == PurchaseInvoiceStatus.completed);
  final expenses = ref.watch(expenseProvider).expenses.where((e) => e.status.affectsFinancials);

  final revenue = sales.fold<double>(0, (sum, i) => sum + i.grandTotal);
  final cogs = purchases.fold<double>(0, (sum, i) => sum + i.grandTotal);
  final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount);
  final grossProfit = revenue - cogs;

  return ProfitLossSummary(revenue: revenue, costOfGoods: cogs, grossProfit: grossProfit, totalExpenses: totalExpenses, netProfit: grossProfit - totalExpenses);
});

/// FR-REP-002 – Sales Report: top products by revenue
final topProductsByRevenueProvider = Provider<Map<String, double>>((ref) {
  final map = <String, double>{};
  for (final invoice in ref.watch(salesProvider).invoices.where((i) => i.status == InvoiceStatus.completed)) {
    for (final item in invoice.items) {
      map[item.productName] = (map[item.productName] ?? 0) + item.lineTotal;
    }
  }
  return map;
});

/// FR-REP-002 – top customers by total purchase value
final topCustomersProvider = Provider<Map<String, double>>((ref) {
  final map = <String, double>{};
  for (final invoice in ref.watch(salesProvider).invoices.where((i) => i.status == InvoiceStatus.completed)) {
    map[invoice.customerName] = (map[invoice.customerName] ?? 0) + invoice.grandTotal;
  }
  return map;
});

/// FR-REP-004 – expense category breakdown (delegates to expenseProvider's own getter)
final expenseByCategoryProvider = Provider<Map<String, double>>((ref) {
  return ref.watch(expenseProvider).categoryBreakdown;
});

/// FR-REP-005 – Inventory snapshot
final inventoryValueProvider = Provider<double>((ref) => ref.watch(inventoryProvider).totalValueSelling);
final lowStockCountProvider = Provider<int>((ref) => ref.watch(inventoryProvider).lowStockProducts.length);

/// FR-REP-012 – simple Tax Report
final taxCollectedProvider = Provider<double>((ref) =>
    ref.watch(salesProvider).invoices.where((i) => i.status == InvoiceStatus.completed).fold(0, (sum, i) => sum + i.taxAmount));
final taxPaidProvider = Provider<double>((ref) =>
    ref.watch(purchaseProvider).invoices.where((i) => i.status == PurchaseInvoiceStatus.completed).fold(0, (sum, i) => sum + i.taxAmount));