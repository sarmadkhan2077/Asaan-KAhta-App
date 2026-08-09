import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/ledger_entry_tile.dart';
import '../../core/widgets/status_badge.dart';
import '../../feature/customer/domain/customer_models.dart';
import '../providers/customer_provider.dart';
import 'add_edit_customer_screen.dart';
import 'record_customer_payment_screen.dart';

/// FR-CUST-004 – View Customer Details
/// FR-CUST-005 – Customer Ledger (tab)
/// FR-CUST-008 – Customer Statement (export button)
/// FR-CUST-011 – Credit Limit warning banner
/// FR-CUST-012 – Notes (tab)
/// FR-CUST-015 – Activity Timeline (tab)
class CustomerDetailScreen extends ConsumerStatefulWidget {
  final String customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  ConsumerState<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider).customers;
    final customer = customers.firstWhere((c) => c.id == widget.customerId);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final isOverLimit = customer.currentBalance > customer.creditLimit && customer.creditLimit > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(customer.name),
        actions: [
          IconButton(
            icon: Icon(customer.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: customer.isFavorite ? AppColors.warning : null),
            onPressed: () => ref.read(customerProvider.notifier).toggleFavorite(customer.id),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddEditCustomerScreen(existing: customer)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primaryLight,
                      child: Text(customer.name[0],
                          style: const TextStyle(fontSize: 20, color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${customer.id} · ${customer.mobile}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 4),
                          StatusBadge(status: customer.status.label),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(currency.format(customer.currentBalance.abs()),
                            style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold,
                              color: customer.currentBalance > 0 ? AppColors.debit : AppColors.credit,
                            )),
                        Text(customer.currentBalance > 0 ? 'Owes you' : 'Settled',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
                if (isOverLimit) ...[ // FR-CUST-011
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Balance exceeds credit limit of ${currency.format(customer.creditLimit)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    _statTile('Total Purchases', currency.format(customer.totalPurchases)),
                    _statTile('Total Payments', currency.format(customer.totalPayments)),
                    _statTile('Credit Limit', currency.format(customer.creditLimit)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        label: 'Record Payment',
                        icon: Icons.payments_outlined,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => RecordCustomerPaymentScreen(customer: customer)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        label: 'Statement', // FR-CUST-008
                        icon: Icons.description_outlined,
                        isOutlined: true,
                        onPressed: () => _showStatementOptions(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: const [
              Tab(text: 'Ledger'),
              Tab(text: 'Notes & Tags'),
              Tab(text: 'Activity'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildLedgerTab(customer),
                _buildNotesTab(customer),
                _buildActivityTab(customer),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // FR-CUST-005 – Customer Ledger tab
  Widget _buildLedgerTab(Customer customer) {
    if (customer.ledger.isEmpty) {
      return const Center(child: Text('No transactions yet', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: customer.ledger.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) => LedgerEntryTile(entry: customer.ledger[customer.ledger.length - 1 - index]),
    );
  }

  // FR-CUST-012 / FR-CUST-016 – Notes & Tags tab
  Widget _buildNotesTab(Customer customer) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: customer.tags.isEmpty
              ? [const Text('No tags added', style: TextStyle(color: AppColors.textSecondary, fontSize: 12))]
              : customer.tags
              .map((t) => Chip(label: Text(t, style: const TextStyle(fontSize: 11.5))))
              .toList(),
        ),
        const SizedBox(height: 20),
        const Text('Notes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        Text(
          customer.notes?.isNotEmpty == true ? customer.notes! : 'No notes added yet',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // FR-CUST-015 – Activity Timeline tab
  Widget _buildActivityTab(Customer customer) {
    if (customer.activity.isEmpty) {
      return const Center(child: Text('No activity recorded', style: TextStyle(color: AppColors.textSecondary)));
    }
    final sorted = [...customer.activity]..sort((a, b) => b.date.compareTo(a.date));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      itemBuilder: (context, index) {
        final item = sorted[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.circle, size: 8, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(item.label, style: const TextStyle(fontSize: 13))),
              Text(DateFormat('d MMM, h:mm a').format(item.date),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        );
      },
    );
  }

  // FR-CUST-008 – export options: PDF, Print, Share
  void _showStatementOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Export as PDF'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.print_outlined),
              title: const Text('Print'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}