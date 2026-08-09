import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../providers/khata_provider.dart';
import '../../core/widgets/khata_entry_tile.dart';
import '../../core/widgets/khata_filter_sheet.dart';
import 'add_ledger_entry_screen.dart';
import 'ledger_entry_detail_screen.dart';

/// FR-LEDGER-003 – View Ledger (unified, across all parties)
/// FR-LEDGER-006 – Search Ledger
/// FR-LEDGER-007 – Filter Ledger
/// This is the "Digital Khata" home screen — the single place that
/// replaces a paper account book, per SRS 2.6.1. Per-party ledgers
/// (already built in the Customer/Supplier modules) are just a
/// filtered view of the same underlying data this screen shows in full.
class KhataScreen extends ConsumerWidget {
  const KhataScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(khataProvider);
    final notifier = ref.read(khataProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Khata'),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: state.filters.isActive,
              smallSize: 8,
              child: const Icon(Icons.filter_list_rounded),
            ),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              builder: (_) => KhataFilterSheet(
                initialFilters: state.filters,
                onApply: notifier.setFilters,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddLedgerEntryScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Entry'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search by ID, party, amount, notes…',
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
          if (state.filters.isActive)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: notifier.clearFilters,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Clear filters', style: TextStyle(fontSize: 12.5)),
                ),
              ),
            ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildList(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, KhataState state) {
    final entries = state.visibleEntries;
    if (entries.isEmpty) {
      return const Center(child: Text('No transactions found', style: TextStyle(color: AppColors.textSecondary)));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return KhataEntryTile(
          entry: entry,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => LedgerEntryDetailScreen(entryId: entry.id)),
          ),
        );
      },
    );
  }
}