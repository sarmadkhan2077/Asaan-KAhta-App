import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../feature/supplier/supplier_model.dart';
import '../providers/supplier_provider.dart';
import 'add_edit_supplier_screen.dart';
import 'supplier_detail_screen.dart';

/// FR-SUP-006 – Search Supplier
/// FR-SUP-007 – Filter Suppliers
class SupplierListScreen extends ConsumerWidget {
  const SupplierListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(supplierProvider);
    final notifier = ref.read(supplierProvider.notifier);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Suppliers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddEditSupplierScreen()),
        ),
        icon: const Icon(Icons.local_shipping_outlined),
        label: const Text('Add Supplier'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by name, company, phone, ID…',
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
                _filterChip(ref, 'All', SupplierFilter.all),
                _filterChip(ref, 'Active', SupplierFilter.active),
                _filterChip(ref, 'Inactive', SupplierFilter.inactive),
                _filterChip(ref, 'Outstanding', SupplierFilter.outstanding),
                _filterChip(ref, 'Recent', SupplierFilter.recent),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildList(context, state, currency),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, SupplierState state, NumberFormat currency) {
    final suppliers = state.visibleSuppliers;
    if (suppliers.isEmpty) {
      return const Center(child: Text('No suppliers found', style: TextStyle(color: AppColors.textSecondary)));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: suppliers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final s = suppliers[index];
        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SupplierDetailScreen(supplierId: s.id)),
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
                  child: Icon(Icons.local_shipping_outlined, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text('${s.id} · ${s.category}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      StatusBadge(status: s.status.label),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      currency.format(s.outstandingBalance),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: s.outstandingBalance > 0 ? AppColors.debit : AppColors.credit,
                      ),
                    ),
                    Text(
                      s.outstandingBalance > 0 ? 'You owe' : 'Settled',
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

  Widget _filterChip(WidgetRef ref, String label, SupplierFilter value) {
    final current = ref.watch(supplierProvider).filter;
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => ref.read(supplierProvider.notifier).setFilter(value),
        selectedColor: AppColors.primaryLight,
        labelStyle: TextStyle(color: selected ? AppColors.primary : AppColors.textSecondary),
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      ),
    );
  }
}