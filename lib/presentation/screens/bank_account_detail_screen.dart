import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../core/widgets/status_badge.dart';
import '../../feature/bankbook/bank models.dart';
import '../providers/bank_provider.dart';
import 'add_bank_transaction_screen.dart';
import 'bank_reconciliation_screen.dart';
import 'add_edit_bank_account_screen.dart';

/// FR-BANK-004 – View Bank Account Details
/// FR-BANK-010 – Bank Statement (export)
/// FR-BANK-013 – Cheque Management (tab)
/// FR-BANK-016 – Bank Reconciliation (button)
class BankAccountDetailScreen extends ConsumerStatefulWidget {
  final String accountId;
  const BankAccountDetailScreen({super.key, required this.accountId});

  @override
  ConsumerState<BankAccountDetailScreen> createState() => _BankAccountDetailScreenState();
}

class _BankAccountDetailScreenState extends ConsumerState<BankAccountDetailScreen> with SingleTickerProviderStateMixin {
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
    final account = ref.watch(bankProvider).accounts.firstWhere((a) => a.id == widget.accountId);
    final transactions = ref.watch(bankProvider).transactionsFor(widget.accountId);
    final cheques = transactions.where((t) => t.chequeNumber != null).toList();
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(account.bankName),
        actions: [
          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditBankAccountScreen(existing: account)))),
        ],
      ),
      floatingActionButton: account.status.allowsTransactions
          ? FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Entry'),
      )
          : null,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(account.accountName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(account.maskedAccountNumber, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          const SizedBox(height: 6),
                          StatusBadge(status: account.status.label),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(currency.format(account.currentBalance), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.secondary)),
                        const Text('Current Balance', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        label: 'Statement',
                        icon: Icons.description_outlined,
                        isOutlined: true,
                        onPressed: () => _showStatementOptions(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        label: 'Reconcile',
                        icon: Icons.fact_check_outlined,
                        isOutlined: true,
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BankReconciliationScreen(accountId: account.id))),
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
            tabs: const [Tab(text: 'Transactions'), Tab(text: 'Cheques')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTransactionsTab(transactions, currency),
                _buildChequesTab(cheques, currency),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsTab(List<BankTransaction> transactions, NumberFormat currency) {
    if (transactions.isEmpty) {
      return const Center(child: Text('No transactions yet', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: transactions.length,
      separatorBuilder: (_, __) => const Divider(height: 20),
      itemBuilder: (context, index) {
        final t = transactions[index];
        return Row(
          children: [
            Icon(t.type.isInflow ? Icons.south_west_rounded : Icons.north_east_rounded, size: 16, color: t.type.isInflow ? AppColors.credit : AppColors.debit),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.description, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  Text('${t.type.label} · ${DateFormat('d MMM yyyy').format(t.date)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${t.type.isInflow ? '+' : '-'} ${currency.format(t.amount)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: t.type.isInflow ? AppColors.credit : AppColors.debit)),
                Text('Bal: ${currency.format(t.closingBalance)}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildChequesTab(List<BankTransaction> cheques, NumberFormat currency) {
    if (cheques.isEmpty) {
      return const Center(child: Text('No cheques recorded', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: cheques.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final c = cheques[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cheque #${c.chequeNumber}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(currency.format(c.amount), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    if (c.chequeDueDate != null)
                      Text('Due: ${DateFormat('d MMM yyyy').format(c.chequeDueDate!)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              PopupMenuButton<ChequeStatus>(
                onSelected: (status) => ref.read(bankProvider.notifier).updateChequeStatus(c.id, status),
                itemBuilder: (context) => ChequeStatus.values.map((s) => PopupMenuItem(value: s, child: Text(s.label))).toList(),
                child: StatusBadge(status: c.chequeStatus?.label ?? 'Issued'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.south_west_rounded, color: AppColors.credit),
              title: const Text('Record Deposit'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => AddBankTransactionScreen(accountId: widget.accountId, isDeposit: true)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.north_east_rounded, color: AppColors.debit),
              title: const Text('Record Withdrawal'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => AddBankTransactionScreen(accountId: widget.accountId, isDeposit: false)));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showStatementOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(leading: const Icon(Icons.picture_as_pdf_outlined), title: const Text('Export as PDF'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.table_chart_outlined), title: const Text('Export as CSV'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.grid_on_rounded), title: const Text('Export as XLSX'), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}