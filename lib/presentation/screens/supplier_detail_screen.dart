import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/ledger_entry_tile.dart';
import '../../core/widgets/status_badge.dart';
import '../../feature/supplier/supplier_model.dart';
import '../providers/supplier_provider.dart';
import 'add_edit_supplier_screen.dart';
import 'record_supplier_payment_screen.dart';

/// FR-SUP-004 – View Supplier Details
/// FR-SUP-005 – Supplier Ledger
/// FR-SUP-008 – Supplier Statement (export)
class SupplierDetailScreen extends ConsumerStatefulWidget {
  final String supplierId;
  const SupplierDetailScreen({super.key, required this.supplierId});

  @override
  ConsumerState<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends ConsumerState<SupplierDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = ref.watch(supplierProvider).suppliers;
    final supplier = suppliers.firstWhere((s) => s.id == widget.supplierId);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(supplier.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddEditSupplierScreen(existing: supplier)),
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
                    const CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(Icons.local_shipping_outlined, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (supplier.companyName != null)
                            Text(supplier.companyName!,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          Text('${supplier.id} · ${supplier.mobile}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 4),
                          StatusBadge(status: supplier.status.label),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(currency.format(supplier.outstandingBalance),
                            style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold,
                              color: supplier.outstandingBalance > 0 ? AppColors.debit : AppColors.credit,
                            )),
                        Text(supplier.outstandingBalance > 0 ? 'You owe' : 'Settled',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _statTile('Total Purchases', currency.format(supplier.totalPurchases)),
                    _statTile('Total Payments', currency.format(supplier.totalPayments)),
                    _statTile('Category', supplier.category),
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
                          MaterialPageRoute(builder: (_) => RecordSupplierPaymentScreen(supplier: supplier)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        label: 'Statement', // FR-SUP-008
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
            tabs: const [Tab(text: 'Ledger'), Tab(text: 'Notes & Activity')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildLedgerTab(supplier), _buildNotesTab(supplier)],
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
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildLedgerTab(Supplier supplier) {
    if (supplier.ledger.isEmpty) {
      return const Center(child: Text('No transactions yet', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: supplier.ledger.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) => LedgerEntryTile(entry: supplier.ledger[supplier.ledger.length - 1 - index]),
    );
  }

  Widget _buildNotesTab(Supplier supplier) {
    final sorted = [...supplier.activity]..sort((a, b) => b.date.compareTo(a.date));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Notes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        Text(
          supplier.notes?.isNotEmpty == true ? supplier.notes! : 'No notes added yet',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        const Text('Activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 8),
        ...sorted.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.circle, size: 8, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(item.label, style: const TextStyle(fontSize: 13))),
              Text(DateFormat('d MMM, h:mm a').format(item.date),
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        )),
      ],
    );
  }

  void _showStatementOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('Export as PDF'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.print_outlined), title: const Text('Print'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.share_outlined), title: const Text('Share'), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}