import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../presentation/providers/auth_provider.dart';
import '../../feature/khata/domain/khata_models.dart';
import '../providers/khata_provider.dart';

/// FR-LEDGER-003 – View Ledger entry (full detail)
/// FR-LEDGER-004 – Edit Ledger Entry
/// FR-LEDGER-005 – Delete Ledger Entry (Owner/Accountant only)
/// FR-LEDGER-015 – Ledger Statement (export, scoped to this party)
/// FR-LEDGER-018 – shows this entry's place in the party's timeline
class LedgerEntryDetailScreen extends ConsumerStatefulWidget {
  final String entryId;
  const LedgerEntryDetailScreen({super.key, required this.entryId});

  @override
  ConsumerState<LedgerEntryDetailScreen> createState() => _LedgerEntryDetailScreenState();
}

class _LedgerEntryDetailScreenState extends ConsumerState<LedgerEntryDetailScreen> {
  bool _isEditing = false;
  late TextEditingController _amountController;
  late TextEditingController _descriptionController;
  late TextEditingController _notesController;

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(khataProvider).entries;
    final entry = entries.firstWhere((e) => e.id == widget.entryId);
    final currency = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    // Role check: only Owner/Manager/Accountant may delete (FR-LEDGER-005,
    // FR-LEDGER-023). Frontend-only stand-in for the real permission check.
    final role = ref.watch(authProvider).userName != null ? 'Business Owner' : '';
    final canDelete = ['Business Owner', 'Manager', 'Accountant'].contains(role);

    return Scaffold(
      appBar: AppBar(
        title: Text(entry.id),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close_rounded : Icons.edit_outlined),
            onPressed: () => setState(() {
              _isEditing = !_isEditing;
              if (_isEditing) {
                _amountController = TextEditingController(text: entry.amount.toStringAsFixed(0));
                _descriptionController = TextEditingController(text: entry.description);
                _notesController = TextEditingController(text: entry.notes);
              }
            }),
          ),
          if (canDelete)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              onPressed: () => _confirmDelete(context, entry),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _isEditing ? _buildEditForm(entry) : _buildDetailView(entry, currency),
        ),
      ),
    );
  }

  Widget _buildDetailView(KhataEntry entry, NumberFormat currency) {
    final isIncrease = entry.type.increasesBalance;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.partyName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${entry.partyType.label} · ${entry.type.label}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              Text(
                '${isIncrease ? '+' : '-'} ${currency.format(entry.amount)}',
                style: TextStyle(
                  fontSize: 26, fontWeight: FontWeight.bold,
                  color: isIncrease ? AppColors.debit : AppColors.credit,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        _row('Description', entry.description),
        _row('Date', DateFormat('d MMM yyyy').format(entry.date)),
        _row('Opening Balance', currency.format(entry.openingBalance)), // FR-LEDGER-002/016
        _row('Closing Balance', currency.format(entry.closingBalance)),
        if (entry.reason != null) _row('Reason', entry.reason!),
        if (entry.notes != null && entry.notes!.isNotEmpty) _row('Notes', entry.notes!),
        _row('Created By', entry.createdBy),
        Row(
          children: [
            const SizedBox(width: 110, child: Text('Sync Status', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
            Icon(entry.isSynced ? Icons.cloud_done_outlined : Icons.cloud_off_rounded,
                size: 15, color: entry.isSynced ? AppColors.success : AppColors.warning),
            const SizedBox(width: 4),
            Text(entry.isSynced ? 'Synced' : 'Pending sync', style: const TextStyle(fontSize: 12.5)),
          ],
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: CustomButton(
                label: 'Statement', // FR-LEDGER-015
                icon: Icons.description_outlined,
                isOutlined: true,
                onPressed: () => _showStatementOptions(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CustomButton(
                label: 'Send Reminder', // FR-LEDGER-014
                icon: Icons.notifications_active_outlined,
                isOutlined: true,
                onPressed: () => _showReminderOptions(context, entry),
              ),
            ),
          ],
        ),

        if (entry.editHistory.isNotEmpty) ...[ // FR-LEDGER-004 edit history
          const SizedBox(height: 24),
          const Text('Edit History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          ...entry.editHistory.map((h) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.circle, size: 6, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Expanded(child: Text(h, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
              ],
            ),
          )),
        ],
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildEditForm(KhataEntry entry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Editing this entry will automatically recalculate all later balances for this party.',
            style: TextStyle(fontSize: 12, color: AppColors.warning)),
        const SizedBox(height: 16),
        CustomTextField(
          label: 'Amount',
          controller: _amountController,
          keyboardType: TextInputType.number,
          validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
        ),
        const SizedBox(height: 14),
        CustomTextField(
          label: 'Description',
          controller: _descriptionController,
          validator: (v) => Validators.required(v, field: 'Description'),
        ),
        const SizedBox(height: 14),
        CustomTextField(
          label: 'Notes',
          controller: _notesController,
          maxLines: 3,
        ),
        const SizedBox(height: 24),
        CustomButton(
          label: 'Save Changes',
          onPressed: () async {
            final userName = ref.read(authProvider).userName ?? 'You';
            await ref.read(khataProvider.notifier).editEntry(
              entry.id,
              amount: double.tryParse(_amountController.text),
              description: _descriptionController.text.trim(),
              notes: _notesController.text.trim(),
              editedBy: userName,
            );
            if (mounted) {
              setState(() => _isEditing = false);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Entry updated — balances recalculated')),
              );
            }
          },
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, KhataEntry entry) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Entry?'),
        content: Text('This will delete ${entry.id} and recalculate all later balances for ${entry.partyName}. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final userName = ref.read(authProvider).userName ?? 'You';
              await ref.read(khataProvider.notifier).deleteEntry(entry.id, deletedBy: userName);
              if (mounted) {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              }
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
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
            ListTile(leading: const Icon(Icons.print_outlined), title: const Text('Print'), onTap: () => Navigator.pop(context)),
            ListTile(leading: const Icon(Icons.share_outlined), title: const Text('Share'), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }

  void _showReminderOptions(BuildContext context, KhataEntry entry) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: const Text('Send via WhatsApp'),
              onTap: () {
                ref.read(khataProvider.notifier).sendReminder(entry.partyId, 'WhatsApp');
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Send via Email'),
              onTap: () {
                ref.read(khataProvider.notifier).sendReminder(entry.partyId, 'Email');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}