import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/business_provider.dart';
import 'business_settings_screen.dart';
import 'business_switcher_screen.dart';
import 'reports_hub_screen.dart';
import 'notification_center_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final currentBusiness = ref.watch(businessProvider).currentBusiness;

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Business Profile Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primaryLight,
                      child: const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentBusiness?.name ?? 'No Business',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          Text(
                            currentBusiness?.businessType ?? 'Business Profile',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                      onPressed: currentBusiness == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessSettingsScreen(businessId: currentBusiness.id))),
                    ),
                  ],
                ),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _actionIcon(context, Icons.bar_chart_rounded, 'Reports', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsHubScreen()))),
                    _actionIcon(context, Icons.notifications_active_outlined, 'Alerts', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationCenterScreen()))),
                    _actionIcon(context, Icons.settings_outlined, 'Settings', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _sectionLabel('Business Tools'),
          _menuTile(context, Icons.swap_horiz_rounded, 'Switch Business', 'Manage multiple shops', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessSwitcherScreen()))),
          _menuTile(context, Icons.people_outline_rounded, 'Manage Team', 'Add staff and assign roles', currentBusiness == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessSettingsScreen(businessId: currentBusiness.id)))),
          _menuTile(context, Icons.cloud_upload_outlined, 'Backup Data', 'Sync your data to cloud', () => _showSnack(context, 'Backup started...')),

          const SizedBox(height: 24),
          _sectionLabel('Support & Help'),
          _menuTile(context, Icons.help_outline_rounded, 'Help Center', 'Tutorials and FAQs', () => {}),
          _menuTile(context, Icons.chat_outlined, 'Contact Support', 'Talk to us on WhatsApp', () => {}),
          _menuTile(context, Icons.info_outline_rounded, 'About AsaanKata', 'Version 1.0.0', () => {}),

          const SizedBox(height: 32),
          Center(
            child: TextButton.icon(
              onPressed: () => ref.read(authProvider.notifier).logout(),
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('Log Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Made with ❤️ for Small Businesses',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 12),
    child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5)),
  );

  Widget _actionIcon(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _menuTile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback? onTap) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
    );
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
