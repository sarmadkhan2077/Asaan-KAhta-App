import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../core/widgets/status_badge.dart';
import '../../feature/bankbook/bank_models.dart';
import '../providers/bank_provider.dart';
import 'add_edit_bank_account_screen.dart';
import 'bank_account_detail_screen.dart';
import 'cash_transfer_screen.dart';

/// FR-BANK-004 – View Bank Account Details (list view)
/// FR-BANK-020 – Bank Analytics summary (Total Bank Balance header)
class BankAccountsScreen extends ConsumerWidget {
  const BankAccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bankProvider);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Book'),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            tooltip: 'Cash <-> Bank Transfer',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CashTransferScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditBankAccountScreen())),
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Add Account'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.secondary, Color(0xFF00695C)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total Bank Balance', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(currency.format(state.totalBankBalance), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('${state.accounts.length} account${state.accounts.length == 1 ? '' : 's'}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...state.accounts.map((account) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BankAccountDetailScreen(accountId: account.id))),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.12), shape: BoxShape.circle),
                      child: const Icon(Icons.account_balance_outlined, color: AppColors.secondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(account.bankName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('${account.accountName} · ${account.maskedAccountNumber}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          const SizedBox(height: 6),
                          StatusBadge(status: account.status.label),
                        ],
                      ),
                    ),
                    Text(currency.format(account.currentBalance), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                  ],
                ),
              ),
            ),
          )),
        ],
      ),
    );
  }
}