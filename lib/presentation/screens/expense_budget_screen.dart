import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../providers/expense_provider.dart';

/// FR-EXP-012 – Budget Management: compares Budget vs Actual vs
/// Remaining per category, with the same 80%/100% alert thresholds
/// shown on the list screen, visualized here as progress bars.
class ExpenseBudgetScreen extends ConsumerWidget {
  const ExpenseBudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expenseProvider);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Category Budgets'),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => _showSetBudgetDialog(context, ref))],
      ),
      body: state.budgets.isEmpty
          ? const Center(child: Text('No budgets set yet', style: TextStyle(color: AppColors.textSecondary)))
          : ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.budgets.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final budget = state.budgets[index];
          final spent = state.spentInCategory(budget.category);
          final ratio = budget.monthlyLimit == 0 ? 0.0 : (spent / budget.monthlyLimit).clamp(0, 1.5).toDouble();
          final color = ratio >= 1.0 ? AppColors.error : (ratio >= 0.8 ? AppColors.warning : AppColors.success);

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(budget.category, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('${(ratio * 100).toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: ratio.clamp(0, 1), minHeight: 8, backgroundColor: AppColors.background, valueColor: AlwaysStoppedAnimation(color)),
                ),
                const SizedBox(height: 8),
                Text('${currency.format(spent)} of ${currency.format(budget.monthlyLimit)} spent this month', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showSetBudgetDialog(BuildContext context, WidgetRef ref) {
    String? category = ref.read(expenseProvider).categories.first;
    final amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Set Category Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: category,
                items: ref.read(expenseProvider).categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setDialogState(() => category = v),
              ),
              const SizedBox(height: 12),
              TextField(controller: amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Limit (Rs.)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final limit = double.tryParse(amountController.text);
                if (category != null && limit != null) {
                  ref.read(expenseProvider.notifier).setBudget(category!, limit);
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}