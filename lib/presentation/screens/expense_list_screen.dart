import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../core/widgets/status_badge.dart';
import '../../feature/expense/expense_models.dart';
import '../providers/expense_provider.dart';
import 'add_expense_screen.dart';
import 'expense_budget_screen.dart';

/// FR-EXP-015/016 – Search & Filter, FR-EXP-017 – Analytics summary,
/// FR-EXP-013 – Budget alert banner shown inline when relevant.
class ExpenseListScreen extends ConsumerWidget {
  const ExpenseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expenseProvider);
    final notifier = ref.read(expenseProvider.notifier);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(icon: const Icon(Icons.pie_chart_outline_rounded), tooltip: 'Budgets', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseBudgetScreen()))),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.debit, Color(0xFF8E1B1B)]), borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('This Month', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(currency.format(state.totalThisMonth), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          _buildBudgetAlerts(state, currency),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by title, category, vendor…',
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

  /// FR-EXP-013 – 80%/100%/exceeded budget alerts
  Widget _buildBudgetAlerts(ExpenseState state, NumberFormat currency) {
    final alerts = <Widget>[];
    for (final budget in state.budgets) {
      final spent = state.spentInCategory(budget.category);
      final ratio = budget.monthlyLimit == 0 ? 0.0 : spent / budget.monthlyLimit;
      if (ratio >= 0.8) {
        final color = ratio >= 1.0 ? AppColors.error : AppColors.warning;
        alerts.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ratio >= 1.0
                        ? '${budget.category} budget exceeded (${currency.format(spent)} / ${currency.format(budget.monthlyLimit)})'
                        : '${budget.category} budget at ${(ratio * 100).toStringAsFixed(0)}% (${currency.format(spent)} / ${currency.format(budget.monthlyLimit)})',
                    style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ));
      }
    }
    return Column(children: alerts);
  }

  Widget _buildList(BuildContext context, ExpenseState state, NumberFormat currency) {
    final expenses = state.visibleExpenses;
    if (expenses.isEmpty) {
      return const Center(child: Text('No expenses recorded', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      itemCount: expenses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final e = expenses[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.debit.withOpacity(0.12), shape: BoxShape.circle),
                child: const Icon(Icons.receipt_long_outlined, size: 16, color: AppColors.debit),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                    Text('${e.category} · ${DateFormat('d MMM yyyy').format(e.date)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    StatusBadge(status: e.status.label),
                  ],
                ),
              ),
              Text(currency.format(e.amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.debit)),
            ],
          ),
        );
      },
    );
  }
}