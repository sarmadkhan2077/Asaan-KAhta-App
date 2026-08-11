import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/business_provider.dart';
import 'business_settings_screen.dart';
import 'business_switcher_screen.dart';
import '../providers/notification_provider.dart';
import '../providers/settings_provider.dart';

/// The Settings hub (SRS 2.15). Deliberately structured as mostly a
/// LINKS screen rather than re-implementing settings that already
/// live in the Business module (Profile, Team, Tax, Preferences —
/// FR-SET-001/002/003/016/017/018 all point there) or the Notification
/// module (FR-SET-014 points to its own preferences screen). Only the
/// device/app-level settings that don't belong anywhere else — Theme,
/// Language, Security, Data, Reset — are implemented directly here.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final auth = ref.watch(authProvider);
    final currentBusiness = ref.watch(businessProvider).currentBusiness;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Account header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                CircleAvatar(radius: 26, backgroundColor: AppColors.primaryLight, child: Text(auth.userName?.isNotEmpty == true ? auth.userName![0] : '?', style: const TextStyle(fontSize: 18, color: AppColors.primary, fontWeight: FontWeight.bold))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(auth.userName ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(auth.userEmail ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _sectionLabel('Business'), // FR-SET-001/002/003/016/017/018
          _settingsTile(context, icon: Icons.storefront_outlined, title: 'Business Profile & Settings',
              subtitle: currentBusiness?.name ?? 'No business selected',
              onTap: currentBusiness == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessSettingsScreen(businessId: currentBusiness.id)))),
          _settingsTile(context, icon: Icons.swap_horiz_rounded, title: 'Switch / Manage Businesses',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessSwitcherScreen()))),

          const SizedBox(height: 20),
          _sectionLabel('Preferences'), // FR-SET-006/007
          _settingsTile(context, icon: Icons.dark_mode_outlined, title: 'Theme',
              subtitle: _themeLabel(settings.themeMode),
              onTap: () => _showThemeSheet(context, ref)),
          _settingsTile(context, icon: Icons.language_rounded, title: 'Language',
              subtitle: settings.language,
              onTap: () => _showLanguageSheet(context, ref)),
          _settingsTile(context, icon: Icons.notifications_outlined, title: 'Notification Preferences',
              onTap: () => _showNotificationPrefsSheet(context, ref)),

          const SizedBox(height: 20),
          _sectionLabel('Security'), // FR-SET-009/010
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.fingerprint_rounded, color: AppColors.primary),
            title: const Text('Biometric Login', style: TextStyle(fontSize: 13.5)),
            subtitle: const Text('Needs local_auth package to actually enforce', style: TextStyle(fontSize: 10.5)),
            value: settings.biometricLoginEnabled,
            onChanged: (v) => ref.read(settingsProvider.notifier).setBiometricLogin(v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.lock_clock_outlined, color: AppColors.primary),
            title: const Text('Auto-Lock', style: TextStyle(fontSize: 13.5)),
            subtitle: Text('Lock app after ${settings.autoLockMinutes} minutes of inactivity', style: const TextStyle(fontSize: 10.5)),
            value: settings.autoLockEnabled,
            onChanged: (v) => ref.read(settingsProvider.notifier).setAutoLock(v),
          ),
          _settingsTile(context, icon: Icons.password_rounded, title: 'Change Password', onTap: () => _showComingSoon(context)),

          const SizedBox(height: 20),
          _sectionLabel('Data'), // FR-SET-012/013
          _settingsTile(context, icon: Icons.upload_file_outlined, title: 'Import Data', subtitle: 'CSV / XLSX (needs file_picker + csv package)', onTap: () => _showComingSoon(context)),
          _settingsTile(context, icon: Icons.download_outlined, title: 'Export Data', subtitle: 'PDF / CSV / XLSX', onTap: () => _showComingSoon(context)),
          _settingsTile(context, icon: Icons.devices_outlined, title: 'Device Management', subtitle: 'View & manage logged-in devices', onTap: () => _showComingSoon(context)),

          const SizedBox(height: 20),
          _sectionLabel('About'),
          _settingsTile(context, icon: Icons.info_outline, title: 'App Version', subtitle: '1.0.0'),
          _settingsTile(context, icon: Icons.restart_alt_rounded, title: 'Reset Settings to Default',
              onTap: () => _confirmReset(context, ref)),

          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: () => ref.read(authProvider.notifier).logout(),
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('Log Out', style: TextStyle(color: AppColors.error)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5)),
  );

  Widget _settingsTile(BuildContext context, {required IconData icon, required String title, String? subtitle, VoidCallback? onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontSize: 13.5)),
        subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(fontSize: 11)) : null,
        trailing: onTap != null ? const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary) : null,
        onTap: onTap,
      ),
    );
  }

  String _themeLabel(AppThemeMode mode) => switch (mode) { AppThemeMode.light => 'Light', AppThemeMode.dark => 'Dark', AppThemeMode.system => 'System Default' };

  void _showThemeSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: AppThemeMode.values.map((mode) => ListTile(
            title: Text(_themeLabel(mode)),
            trailing: ref.read(settingsProvider).themeMode == mode ? const Icon(Icons.check, color: AppColors.primary) : null,
            onTap: () { ref.read(settingsProvider.notifier).setThemeMode(mode); Navigator.pop(context); },
          )).toList(),
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: ['English', 'Urdu'].map((lang) => ListTile(
            title: Text(lang),
            trailing: ref.read(settingsProvider).language == lang ? const Icon(Icons.check, color: AppColors.primary) : null,
            onTap: () { ref.read(settingsProvider.notifier).setLanguage(lang); Navigator.pop(context); },
          )).toList(),
        ),
      ),
    );
  }

  void _showNotificationPrefsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Consumer(
          builder: (context, sheetRef, _) {
            final prefs = sheetRef.watch(notificationProvider).preferences;
            final notifier = sheetRef.read(notificationProvider.notifier);
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Notification Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Payment Reminders', style: TextStyle(fontSize: 13)), value: prefs.paymentReminders, onChanged: (v) => notifier.updatePreferences(prefs.copyWith(paymentReminders: v))),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Stock Alerts', style: TextStyle(fontSize: 13)), value: prefs.stockAlerts, onChanged: (v) => notifier.updatePreferences(prefs.copyWith(stockAlerts: v))),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Expense Reminders', style: TextStyle(fontSize: 13)), value: prefs.expenseReminders, onChanged: (v) => notifier.updatePreferences(prefs.copyWith(expenseReminders: v))),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Daily Summary', style: TextStyle(fontSize: 13)), value: prefs.dailySummary, onChanged: (v) => notifier.updatePreferences(prefs.copyWith(dailySummary: v))),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('System Notifications', style: TextStyle(fontSize: 13)), value: prefs.systemNotifications, onChanged: (v) => notifier.updatePreferences(prefs.copyWith(systemNotifications: v))),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Settings?'),
        content: const Text('This resets theme, language, and security preferences to their defaults. Business data is not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(onPressed: () { ref.read(settingsProvider.notifier).resetToDefaults(); Navigator.pop(dialogContext); }, child: const Text('Reset', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Needs backend/package integration — flagged as a build seam')));
  }
}