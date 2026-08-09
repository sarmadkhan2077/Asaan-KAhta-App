import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/status_badge.dart';
import '../../feature/business/domain/business_model.dart';
import '../providers/business_provider.dart';
import 'create_edit_business_screen.dart';
import 'invite_team_member_screen.dart';

/// The settings hub for one business — a single screen with 4 tabs
/// instead of 4 separate screens, since they're all "manage this
/// business" actions a user flips between quickly:
///   Profile   -> FR-BUS-003, 004, 006-013 (view + edit + delete + status)
///   Team      -> FR-BUS-016, 017 (invite, change role, activate/remove)
///   Preferences -> FR-BUS-020
///   Audit Log -> FR-BUS-021
class BusinessSettingsScreen extends ConsumerStatefulWidget {
  final String businessId;
  const BusinessSettingsScreen({super.key, required this.businessId});

  @override
  ConsumerState<BusinessSettingsScreen> createState() => _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState extends ConsumerState<BusinessSettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final business = ref.watch(businessProvider).businesses.firstWhere((b) => b.id == widget.businessId);

    return Scaffold(
      appBar: AppBar(
        title: Text(business.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CreateEditBusinessScreen(existing: business)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: const [
              Tab(text: 'Profile'),
              Tab(text: 'Team'),
              Tab(text: 'Preferences'),
              Tab(text: 'Audit Log'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _ProfileTab(business: business),
                _TeamTab(business: business),
                _PreferencesTab(business: business),
                _AuditLogTab(business: business),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// FR-BUS-004 (Delete), FR-BUS-013 (Status), FR-BUS-006/007/009-012 (view)
class _ProfileTab extends ConsumerWidget {
  final Business business;
  const _ProfileTab({required this.business});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _infoRow('Business Type', business.businessType),
        _infoRow('Address', '${business.streetAddress}, ${business.city}, ${business.country}'),
        _infoRow('Phone', business.phone),
        _infoRow('Email', business.email),
        _infoRow('Currency', business.currency),
        _infoRow('Language', business.language),
        _infoRow('Time Zone', business.timeZone),
        _infoRow('Tax', business.taxEnabled ? '${business.taxName} · ${business.taxPercentage}%' : 'Disabled'),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Status', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const Spacer(),
            StatusBadge(status: business.status.label),
          ],
        ),
        const SizedBox(height: 20),

        // FR-BUS-013 – change status
        const Text('Change Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: BusinessStatus.values.map((s) {
            return ChoiceChip(
              label: Text(s.label, style: const TextStyle(fontSize: 12)),
              selected: business.status == s,
              onSelected: (_) => ref.read(businessProvider.notifier).setStatus(business.id, s),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        // FR-BUS-019 – manual backup
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(businessProvider.notifier).triggerBackup(business.id);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup completed')));
            }
          },
          icon: const Icon(Icons.cloud_upload_outlined),
          label: const Text('Backup Now'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        const SizedBox(height: 10),

        // FR-BUS-018 – verification documents
        OutlinedButton.icon(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Document upload goes here (Business Registration, Tax Certificate, National ID)')),
          ),
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Upload Verification Documents'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        const SizedBox(height: 24),

        // FR-BUS-004 – Delete Business (Owner only)
        CustomButton(
          label: 'Delete Business',
          icon: Icons.delete_outline_rounded,
          color: AppColors.error,
          onPressed: () => _confirmDelete(context, ref),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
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

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Business?'),
        content: const Text(
          'This action is irreversible. All customers, suppliers, inventory, transactions, and reports for this business will be permanently removed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(businessProvider.notifier).deleteBusiness(business.id);
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

/// FR-BUS-016 (Invite) + FR-BUS-017 (manage users)
class _TeamTab extends ConsumerWidget {
  final Business business;
  const _TeamTab({required this.business});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => InviteTeamMemberScreen(businessId: business.id)),
        ),
        child: const Icon(Icons.person_add_alt_1_rounded),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: business.team.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final member = business.team[index];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(member.name.isNotEmpty ? member.name[0] : '?',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(member.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          if (member.isPending) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                              child: const Text('Pending', style: TextStyle(fontSize: 9.5, color: AppColors.warning, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ],
                      ),
                      Text(member.email, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                if (member.role != TeamRole.owner)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      final notifier = ref.read(businessProvider.notifier);
                      if (value == 'remove') {
                        notifier.removeTeamMember(business.id, member.id);
                      } else if (value == 'toggle') {
                        notifier.toggleTeamMemberActive(business.id, member.id);
                      } else {
                        final role = TeamRole.values.firstWhere((r) => r.name == value);
                        notifier.updateTeamMemberRole(business.id, member.id, role);
                      }
                    },
                    itemBuilder: (context) => [
                      ...TeamRole.values.where((r) => r != TeamRole.owner).map(
                            (r) => PopupMenuItem(value: r.name, child: Text('Set as ${r.label}')),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(value: 'toggle', child: Text(member.isActive ? 'Deactivate' : 'Activate')),
                      const PopupMenuItem(value: 'remove', child: Text('Remove', style: TextStyle(color: AppColors.error))),
                    ],
                    child: Chip(
                      label: Text(member.role.label, style: const TextStyle(fontSize: 10.5)),
                      backgroundColor: AppColors.primaryLight,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else
                  const Chip(
                    label: Text('Owner', style: TextStyle(fontSize: 10.5, color: Colors.white)),
                    backgroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// FR-BUS-020 – Business Preferences
class _PreferencesTab extends ConsumerWidget {
  final Business business;
  const _PreferencesTab({required this.business});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = business.preferences;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _prefDropdown(context, ref, 'Invoice Template', prefs.invoiceTemplate,
            ['Classic', 'Modern', 'Minimal'], (v) => prefs.copyWith(invoiceTemplate: v)),
        _prefDropdown(context, ref, 'Date Format', prefs.dateFormat,
            ['DD/MM/YYYY', 'MM/DD/YYYY', 'YYYY-MM-DD'], (v) => prefs.copyWith(dateFormat: v)),
        _prefDropdown(context, ref, 'Time Format', prefs.timeFormat,
            ['12-hour', '24-hour'], (v) => prefs.copyWith(timeFormat: v)),
        _prefDropdown(context, ref, 'Theme', prefs.theme,
            ['Light', 'Dark', 'System'], (v) => prefs.copyWith(theme: v)),
        _prefDropdown(context, ref, 'Default Payment Method', prefs.defaultPaymentMethod,
            ['Cash', 'Bank Transfer', 'Cheque', 'Online'], (v) => prefs.copyWith(defaultPaymentMethod: v)),
      ],
    );
  }

  Widget _prefDropdown(BuildContext context, WidgetRef ref, String label, String value,
      List<String> options, BusinessPreferences Function(String) update) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        items: options.map((o) => DropdownMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 13)))).toList(),
        onChanged: (v) {
          if (v != null) {
            ref.read(businessProvider.notifier).updatePreferences(business.id, update(v));
          }
        },
      ),
    );
  }
}

/// FR-BUS-021 – Business Audit Log
class _AuditLogTab extends StatelessWidget {
  final Business business;
  const _AuditLogTab({required this.business});

  @override
  Widget build(BuildContext context) {
    final sorted = [...business.auditLog]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (sorted.isEmpty) {
      return const Center(child: Text('No activity recorded', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const Divider(height: 20),
      itemBuilder: (context, index) {
        final entry = sorted[index];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.history_rounded, size: 16, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.action, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  Text(
                    '${entry.userName} · ${DateFormat('d MMM yyyy, h:mm a').format(entry.timestamp)} · ${entry.device}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}