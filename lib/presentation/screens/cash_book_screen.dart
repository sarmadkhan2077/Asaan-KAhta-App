import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../feature/cashbook/cash_models.dart';
import '../providers/cash_provider.dart';
import 'add_cash_transaction_screen.dart';
import 'cash_transaction_detail_screen.dart';
import 'cash_reconciliation_screen.dart';

/// FR-CASH-004 – View Cash Book
/// FR-CASH-009 – Daily Cash Summary (header card)
/// FR-CASH-011/012 – Search & Filter
class CashBookScreen extends ConsumerWidget {
  const CashBookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cashProvider);
    final notifier = ref.read(cashProvider.notifier);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cash Book'),
        actions: [
          IconButton(
            icon: const Icon(Icons.fact_check_outlined),
            tooltip: 'Reconcile Cash',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CashReconciliationScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Entry'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildSummaryCard(state, currency),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by ID, category, description…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _dateChip(ref, 'All', CashDateFilter.all),
                _dateChip(ref, 'Today', CashDateFilter.today),
                _dateChip(ref, 'Yesterday', CashDateFilter.yesterday),
                _dateChip(ref, 'This Week', CashDateFilter.thisWeek),
                _dateChip(ref, 'This Month', CashDateFilter.thisMonth),
                const SizedBox(width: 4),
                Container(width: 1, height: 24, color: AppColors.border, margin: const EdgeInsets.symmetric(horizontal: 6)),
                _incomeExpenseChip(ref, 'Income', true),
                _incomeExpenseChip(ref, 'Expense', false),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildList(context, state, currency)),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(CashState state, NumberFormat currency) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Current Cash Balance', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(currency.format(state.currentBalance),
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              _summaryStat("Today's Income", currency.format(state.todayIncome), Icons.arrow_downward_rounded),
              _summaryStat("Today's Expense", currency.format(state.todayExpense), Icons.arrow_upward_rounded),
              _summaryStat('Transactions', '${state.todayTransactions.length}', Icons.receipt_long_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStat(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5), overflow: TextOverflow.ellipsis),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 9.5)),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, CashState state, NumberFormat currency) {
    final transactions = state.visibleTransactions;
    if (transactions.isEmpty) {
      return const Center(child: Text('No transactions found', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: transactions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final t = transactions[index];
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CashTransactionDetailScreen(transactionId: t.id))),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: (t.type.isInflow ? AppColors.credit : AppColors.debit).withOpacity(0.12), shape: BoxShape.circle),
                  child: Icon(t.type.isInflow ? Icons.south_west_rounded : Icons.north_east_rounded, size: 16, color: t.type.isInflow ? AppColors.credit : AppColors.debit),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(t.category, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5), overflow: TextOverflow.ellipsis)),
                          if (t.isLocked) ...[const SizedBox(width: 6), const Icon(Icons.lock_outline_rounded, size: 12, color: AppColors.textSecondary)],
                        ],
                      ),
                      Text(t.description, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(DateFormat('d MMM, h:mm a').format(t.date), style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${t.type.isInflow ? '+' : '-'} ${currency.format(t.amount)}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: t.type.isInflow ? AppColors.credit : AppColors.debit)),
                    Text('Bal: ${currency.format(t.closingBalance)}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dateChip(WidgetRef ref, String label, CashDateFilter value) {
    final current = ref.watch(cashProvider).filters.dateFilter;
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => ref.read(cashProvider.notifier).setFilters(ref.read(cashProvider).filters.copyWith(dateFilter: value)),
      ),
    );
  }

  Widget _incomeExpenseChip(WidgetRef ref, String label, bool isIncome) {
    final current = ref.watch(cashProvider).filters.isIncome;
    final selected = current == isIncome;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) {
          final filters = ref.read(cashProvider).filters;
          ref.read(cashProvider.notifier).setFilters(selected ? filters.copyWith(clearIncome: true) : filters.copyWith(isIncome: isIncome));
        },
      ),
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
              title: const Text('Record Cash Income'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AddCashTransactionScreen(isIncome: true)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.north_east_rounded, color: AppColors.debit),
              title: const Text('Record Cash Expense'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AddCashTransactionScreen(isIncome: false)));
              },
            ),
          ],
        ),
      ),
    );
  }
}