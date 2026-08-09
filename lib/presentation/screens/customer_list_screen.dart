import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../feature/customer/domain/customer_models.dart';
import '../providers/customer_provider.dart';
import 'add_edit_customer_screen.dart';
import 'customer_detail_screen.dart';

/// FR-CUST-006 – Search Customer (instant results)
/// FR-CUST-007 – Customer Filters
class CustomerListScreen extends ConsumerWidget {
  const CustomerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(customerProvider);
    final notifier = ref.read(customerProvider.notifier);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddEditCustomerScreen()),
        ),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Customer'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by name, phone, ID, address…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip(context, ref, 'All', CustomerFilter.all),
                _filterChip(context, ref, 'Active', CustomerFilter.active),
                _filterChip(context, ref, 'Inactive', CustomerFilter.inactive),
                _filterChip(context, ref, 'Outstanding', CustomerFilter.outstanding),
                _filterChip(context, ref, 'Fully Paid', CustomerFilter.fullyPaid),
                _filterChip(context, ref, 'Recent', CustomerFilter.recent),
                _filterChip(context, ref, 'Favorites', CustomerFilter.favorites),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildList(context, ref, state, currency),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, WidgetRef ref, CustomerState state, NumberFormat currency) {
    final customers = state.visibleCustomers;
    if (customers.isEmpty) {
      return const Center(
        child: Text('No customers found', style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: customers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final c = customers[index];
        final isOwed = c.currentBalance > 0;

        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CustomerDetailScreen(customerId: c.id)),
          ),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(c.name.isNotEmpty ? c.name[0] : '?',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(c.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                overflow: TextOverflow.ellipsis),
                          ),
                          if (c.isFavorite) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.star_rounded, size: 15, color: AppColors.warning),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('${c.id} · ${c.mobile}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      StatusBadge(status: c.status.label),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      currency.format(c.currentBalance.abs()),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: isOwed ? AppColors.debit : AppColors.credit,
                      ),
                    ),
                    Text(
                      isOwed ? 'Owes you' : 'Settled',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filterChip(BuildContext context, WidgetRef ref, String label, CustomerFilter value) {
    final current = ref.watch(customerProvider).filter;
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => ref.read(customerProvider.notifier).setFilter(value),
        selectedColor: AppColors.primaryLight,
        labelStyle: TextStyle(color: selected ? AppColors.primary : AppColors.textSecondary),
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      ),
    );
  }
}