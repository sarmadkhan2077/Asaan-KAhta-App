import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../feature/sales/sales_models.dart';
import '../providers/sales_provider.dart';
import 'create_sales_invoice_screen.dart';
import 'sales_invoice_detail_screen.dart';

/// FR-SALES-022 – Sales Analytics (today's total, shown as header)
/// View + search all invoices (supports FR-SALES-025 export point)
class SalesInvoiceListScreen extends ConsumerWidget {
  const SalesInvoiceListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesProvider);
    final notifier = ref.read(salesProvider.notifier);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Sales Invoices')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateSalesInvoiceScreen())),
        icon: const Icon(Icons.receipt_long_outlined),
        label: const Text('New Invoice'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]), borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Today's Sales", style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(currency.format(state.todaySalesTotal), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by invoice ID or customer…',
                prefixIcon: const Icon(Icons.search),
                filled: true, fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
            ),
          ),
          Expanded(child: _buildList(context, state, currency)),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, SalesState state, NumberFormat currency) {
    final invoices = state.visibleInvoices;
    if (invoices.isEmpty) {
      return const Center(child: Text('No invoices yet — tap "New Invoice" to create one', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: invoices.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final inv = invoices[index];
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SalesInvoiceDetailScreen(invoiceId: inv.id))),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(inv.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      Text(inv.customerName, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text(DateFormat('d MMM yyyy, h:mm a').format(inv.date), style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(currency.format(inv.grandTotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                    const SizedBox(height: 4),
                    StatusBadge(status: inv.status.label),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}