import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';

/// FR-DASH-001 – Display Dashboard header (business name, logo, date/time,
/// user name, role).
/// FR-DASH-021 – global search bar.
/// FR-DASH-022 – Multi-Business dropdown switcher.
class DashboardHeader extends StatelessWidget {
  final String businessName;
  final String userName;
  final String userRole;
  final bool isOffline;
  final DateTime lastSyncTime;
  final ValueChanged<String> onSearch;
  final VoidCallback onSwitchBusiness;
  final VoidCallback onLogout;

  const DashboardHeader({
    super.key,
    required this.businessName,
    required this.userName,
    required this.userRole,
    required this.isOffline,
    required this.lastSyncTime,
    required this.onSearch,
    required this.onSwitchBusiness,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Business logo placeholder
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: onSwitchBusiness, // FR-DASH-022
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          businessName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.expand_more_rounded, color: Colors.white70, size: 20),
                    ],
                  ),
                ),
              ),
              if (isOffline) // FR-DASH-019
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Offline', style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                offset: const Offset(0, 44),
                onSelected: (value) {
                  if (value == 'logout') onLogout();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'profile', child: Text('Profile')),
                  PopupMenuItem(value: 'logout', child: Text('Log Out')),
                ],
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white,
                  child: Text(userName.isNotEmpty ? userName[0] : '?',
                      style: const TextStyle(
                          color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Text(
              '$userName · $userRole  ·  $dateStr',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),

          // FR-DASH-021 – Global Search
          TextField(
            onChanged: onSearch,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search customers, products, invoices…',
              hintStyle: const TextStyle(color: Colors.white70, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              filled: true,
              fillColor: Colors.white.withOpacity(0.15),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}