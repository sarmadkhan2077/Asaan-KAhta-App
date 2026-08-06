import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../presentation/providers/auth_provider.dart';

/// Landing screen after successful login (FR-AUTH-003 Output: "Dashboard displayed").
/// This is a placeholder shell for the Dashboard Module (SRS 4.5) — full
/// charts/summary cards come in the next module we build.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${auth.userName ?? 'User'} 👋'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Dashboard Module coming next:\nBusiness switcher, balance summary cards, '
                'recent transactions, and quick-action buttons will go here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
        ),
      ),
    );
  }
}