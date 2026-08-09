import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/status_badge.dart';
import '../../feature/business/domain/business_model.dart';
import '../providers/business_provider.dart';
import 'create_edit_business_screen.dart';
import 'business_settings_screen.dart';

/// FR-BUS-014 – Multiple Businesses list
/// FR-BUS-015 – Switch Business without logging out.
/// Tapping a business card switches to it (updates currentBusinessId,
/// which every other module's provider can read to scope its data —
/// this is the seam where RLS-per-business would apply on the backend).
class BusinessSwitcherScreen extends ConsumerWidget {
  const BusinessSwitcherScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(businessProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Businesses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateEditBusinessScreen()),
        ),
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('New Business'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: state.businesses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final b = state.businesses[index];
          final isCurrent = b.id == state.currentBusinessId;

          return InkWell(
            onTap: () {
              ref.read(businessProvider.notifier).switchBusiness(b.id); // FR-BUS-015
              Navigator.pop(context);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCurrent ? AppColors.primary : AppColors.border,
                  width: isCurrent ? 1.6 : 1,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primaryLight,
                    child: const Icon(Icons.storefront_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(b.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('${b.businessType} · ${b.city}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            StatusBadge(status: b.status.label),
                            const SizedBox(width: 8),
                            Text('${b.team.length} team member${b.team.length == 1 ? '' : 's'}',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined, color: AppColors.textSecondary),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => BusinessSettingsScreen(businessId: b.id)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}