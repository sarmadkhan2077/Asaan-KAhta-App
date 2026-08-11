import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../presentation/providers/Reports provider.dart';

/// FR-REP-001/013/025 – the Reports hub: Business KPIs, P&L Statement,
/// Top Products, Top Customers, Expense Breakdown, Tax Summary — one
/// screen pulling live from every financial module already built.
/// FR-REP-017/018/019 (Export/Print/Share) are stubs, same policy as
/// every other module's statement/export buttons in this app.
class ReportsHubScreen extends ConsumerWidget {
  const ReportsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kpis = ref.watch(businessKpisProvider);
    final pnl = ref.watch(profitLossProvider);
    final topProducts = ref.watch(topProductsByRevenueProvider);
    final topCustomers = ref.watch(topCustomersProvider);
    final expenseByCategory = ref.watch(expenseByCategoryProvider);
    final taxCollected = ref.watch(taxCollectedProvider);
    final taxPaid = ref.watch(taxPaidProvider);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        actions: [IconButton(icon: const Icon(Icons.ios_share_rounded), onPressed: () => _showExportOptions(context))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // FR-REP-025 – Business KPIs
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.6,
            children: [
              _kpiCard('Total Sales', currency.format(kpis.totalSales), AppColors.credit, Icons.point_of_sale_rounded),
              _kpiCard('Total Purchases', currency.format(kpis.totalPurchases), AppColors.secondary, Icons.shopping_bag_outlined),
              _kpiCard('Total Expenses', currency.format(kpis.totalExpenses), AppColors.debit, Icons.receipt_long_outlined),
              _kpiCard('Net Profit', currency.format(kpis.netProfit), kpis.netProfit >= 0 ? AppColors.credit : AppColors.debit, Icons.trending_up_rounded),
              _kpiCard('Cash + Bank', currency.format(kpis.cashAndBankBalance), AppColors.primary, Icons.account_balance_wallet_outlined),
              _kpiCard('Invoices Issued', '${kpis.totalInvoices}', AppColors.primary, Icons.description_outlined),
            ],
          ),
          const SizedBox(height: 20),

          // FR-REP-010 – Profit & Loss Statement
          _sectionCard(
            title: 'Profit & Loss Statement',
            child: Column(
              children: [
                _plRow('Revenue (Sales)', pnl.revenue, currency),
                _plRow('Cost of Goods (Purchases)', -pnl.costOfGoods, currency),
                const Divider(),
                _plRow('Gross Profit', pnl.grossProfit, currency, bold: true),
                _plRow('Operating Expenses', -pnl.totalExpenses, currency),
                const Divider(),
                _plRow('Net Profit', pnl.netProfit, currency, bold: true, highlight: true),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // FR-REP-006 – Outstanding Receivables/Payables
          _sectionCard(
            title: 'Outstanding Balances',
            child: Row(
              children: [
                Expanded(child: _balanceStat('Receivables', kpis.outstandingReceivables, AppColors.credit, currency)),
                Container(width: 1, height: 40, color: AppColors.border),
                Expanded(child: _balanceStat('Payables', kpis.outstandingPayables, AppColors.debit, currency)),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // FR-REP-002 – Top Products
          if (topProducts.isNotEmpty)
            _sectionCard(title: 'Top Products by Revenue', child: _rankedList(topProducts, currency)),
          if (topProducts.isNotEmpty) const SizedBox(height: 14),

          // FR-REP-002 – Top Customers
          if (topCustomers.isNotEmpty)
            _sectionCard(title: 'Top Customers', child: _rankedList(topCustomers, currency)),
          if (topCustomers.isNotEmpty) const SizedBox(height: 14),

          // FR-REP-004 – Expense Breakdown
          if (expenseByCategory.isNotEmpty)
            _sectionCard(title: 'Expense by Category', child: _rankedList(expenseByCategory, currency)),
          if (expenseByCategory.isNotEmpty) const SizedBox(height: 14),

          // FR-REP-012 – Tax Report
          _sectionCard(
            title: 'Tax Summary',
            child: Row(
              children: [
                Expanded(child: _balanceStat('Tax Collected (Sales)', taxCollected, AppColors.credit, currency)),
                Container(width: 1, height: 40, color: AppColors.border),
                Expanded(child: _balanceStat('Tax Paid (Purchases)', taxPaid, AppColors.debit, currency)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis),
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _plRow(String label, double value, NumberFormat currency, {bool bold = false, bool highlight = false}) {
    final isNegative = value < 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 13.5 : 12.5, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '${isNegative ? '-' : ''}${currency.format(value.abs())}',
            style: TextStyle(
              fontSize: bold ? 14 : 12.5, fontWeight: FontWeight.bold,
              color: highlight ? (value >= 0 ? AppColors.credit : AppColors.debit) : (isNegative ? AppColors.debit : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceStat(String label, double value, Color color, NumberFormat currency) {
    return Column(
      children: [
        Text(currency.format(value), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _rankedList(Map<String, double> data, NumberFormat currency) {
    final sorted = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = sorted.take(5).toList();
    return Column(
      children: top5.map((entry) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(entry.key, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
            Text(currency.format(entry.value), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      )).toList(),
    );
  }

  void _showExportOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('Export as PDF'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.table_chart_outlined), title: const Text('Export as CSV'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.grid_on_rounded), title: const Text('Export as XLSX'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.print_outlined), title: const Text('Print'), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}