import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/business/domain/business_model.dart';

class BusinessState {
  final List<Business> businesses;
  final String? currentBusinessId; // FR-BUS-015 – the active selection
  final bool isLoading;

  const BusinessState({
    this.businesses = const [],
    this.currentBusinessId,
    this.isLoading = true,
  });

  Business? get currentBusiness =>
      businesses.where((b) => b.id == currentBusinessId).firstOrNull;

  BusinessState copyWith({
    List<Business>? businesses,
    String? currentBusinessId,
    bool? isLoading,
  }) {
    return BusinessState(
      businesses: businesses ?? this.businesses,
      currentBusinessId: currentBusinessId ?? this.currentBusinessId,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Frontend-only Business repository/notifier.
/// FR-BUS-014: one user account, multiple independent businesses.
/// FR-BUS-022: creating a business also initializes its default
/// settings — represented here by simply giving the new Business a
/// starter preferences object and an empty team/auditLog, since the
/// actual Cash Book / Expense Categories / Invoice Sequence those
/// modules own will be created by THEIR providers once built.
class BusinessNotifier extends StateNotifier<BusinessState> {
  BusinessNotifier() : super(const BusinessState()) {
    // Remove frontend mock data; real data will come from repositories (Supabase).
    state = state.copyWith(isLoading: false);
  }

  int _nextId = 3;

  Future<void> _loadMockBusinesses() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();

    final business1 = Business(
      id: 'BIZ-001',
      name: 'My Store',
      businessType: 'Wholesale Business',
      description: 'Main retail and wholesale outlet',
      streetAddress: 'Shop 45, Anarkali Bazaar',
      city: 'Lahore',
      country: 'Pakistan',
      phone: '+924212345678',
      whatsapp: '+923001234567',
      email: 'contact@mystore.pk',
      currency: 'PKR',
      language: 'English',
      timeZone: 'Asia/Karachi (GMT+5)',
      taxEnabled: true,
      taxName: 'GST',
      taxPercentage: 17,
      status: BusinessStatus.active,
      createdDate: now.subtract(const Duration(days: 400)),
      team: [
        TeamMember(id: 'T1', name: 'Ahmed Raza', email: 'ahmed@mystore.pk', role: TeamRole.owner, invitedDate: now.subtract(const Duration(days: 400))),
        TeamMember(id: 'T2', name: 'Ali Hassan', email: 'ali@mystore.pk', role: TeamRole.manager, invitedDate: now.subtract(const Duration(days: 90))),
        TeamMember(id: 'T3', name: 'Sara Khan', email: 'sara@mystore.pk', role: TeamRole.cashier, invitedDate: now.subtract(const Duration(days: 30))),
        TeamMember(id: 'T4', name: 'Usman Tariq', email: 'usman@example.com', role: TeamRole.salesStaff, isPending: true, invitedDate: now.subtract(const Duration(days: 1))),
      ],
      auditLog: [
        AuditLogEntry(action: 'Business created', userName: 'Ahmed Raza', timestamp: now.subtract(const Duration(days: 400))),
        AuditLogEntry(action: 'Logo updated', userName: 'Ahmed Raza', timestamp: now.subtract(const Duration(days: 200))),
        AuditLogEntry(action: 'Invited Usman Tariq as Sales Staff', userName: 'Ahmed Raza', timestamp: now.subtract(const Duration(days: 1))),
      ],
    );

    final business2 = Business(
      id: 'BIZ-002',
      name: 'Downtown Branch',
      businessType: 'Clothing Store',
      streetAddress: 'Plot 12, Gulberg III',
      city: 'Lahore',
      country: 'Pakistan',
      phone: '+924298765432',
      email: 'downtown@mystore.pk',
      currency: 'PKR',
      language: 'English',
      timeZone: 'Asia/Karachi (GMT+5)',
      status: BusinessStatus.active,
      createdDate: now.subtract(const Duration(days: 60)),
      team: [
        TeamMember(id: 'T1', name: 'Ahmed Raza', email: 'ahmed@mystore.pk', role: TeamRole.owner, invitedDate: now.subtract(const Duration(days: 60))),
      ],
      auditLog: [
        AuditLogEntry(action: 'Business created', userName: 'Ahmed Raza', timestamp: now.subtract(const Duration(days: 60))),
      ],
    );

    state = state.copyWith(
      isLoading: false,
      businesses: [business1, business2],
      currentBusinessId: business1.id,
    );
  }

  /// FR-BUS-001 + FR-BUS-022 – Create Business (+ default init)
  Future<void> createBusiness(Business draft) async {
    final id = 'BIZ-${(_nextId++).toString().padLeft(3, '0')}';
    final newBusiness = Business(
      id: id,
      name: draft.name,
      businessType: draft.businessType,
      streetAddress: draft.streetAddress,
      city: draft.city,
      country: draft.country,
      phone: draft.phone,
      email: draft.email,
      currency: draft.currency,
      language: draft.language,
      timeZone: draft.timeZone,
      taxEnabled: draft.taxEnabled,
      taxName: draft.taxName,
      taxPercentage: draft.taxPercentage,
      status: BusinessStatus.active,
      createdDate: DateTime.now(),
      team: [
        TeamMember(id: 'T1', name: 'You', email: draft.email, role: TeamRole.owner, invitedDate: DateTime.now()),
      ],
      auditLog: [AuditLogEntry(action: 'Business created', userName: 'You', timestamp: DateTime.now())],
    );
    state = state.copyWith(
      businesses: [...state.businesses, newBusiness],
      currentBusinessId: newBusiness.id, // newly created business becomes active
    );
  }

  /// FR-BUS-003 – Edit Business Information
  Future<void> updateBusiness(Business updated) async {
    final logged = updated.copyWith(
      auditLog: [...updated.auditLog, AuditLogEntry(action: 'Profile updated', userName: 'You', timestamp: DateTime.now())],
    );
    state = state.copyWith(
      businesses: [for (final b in state.businesses) if (b.id == updated.id) logged else b],
    );
  }

  /// FR-BUS-004 – Delete Business (Owner only; screen enforces role
  /// check + confirmation dialog before calling this)
  Future<void> deleteBusiness(String id) async {
    final remaining = state.businesses.where((b) => b.id != id).toList();
    state = state.copyWith(
      businesses: remaining,
      currentBusinessId: state.currentBusinessId == id
          ? (remaining.isNotEmpty ? remaining.first.id : null)
          : state.currentBusinessId,
    );
  }

  /// FR-BUS-015 – Switch Business (no logout required)
  void switchBusiness(String id) {
    state = state.copyWith(currentBusinessId: id);
  }

  /// FR-BUS-013 – change status (Active/Suspended/Archived)
  Future<void> setStatus(String businessId, BusinessStatus status) async {
    state = state.copyWith(
      businesses: [
        for (final b in state.businesses)
          if (b.id == businessId)
            b.copyWith(
              status: status,
              auditLog: [...b.auditLog, AuditLogEntry(action: 'Status changed to ${status.label}', userName: 'You', timestamp: DateTime.now())],
            )
          else
            b,
      ],
    );
  }

  /// FR-BUS-016 – Invite Team Member (stays pending until accepted)
  Future<void> inviteTeamMember(String businessId, String name, String email, TeamRole role) async {
    state = state.copyWith(
      businesses: [
        for (final b in state.businesses)
          if (b.id == businessId)
            b.copyWith(
              team: [
                ...b.team,
                TeamMember(
                  id: 'T${b.team.length + 1}',
                  name: name,
                  email: email,
                  role: role,
                  isPending: true,
                  invitedDate: DateTime.now(),
                ),
              ],
              auditLog: [...b.auditLog, AuditLogEntry(action: 'Invited $name as ${role.label}', userName: 'You', timestamp: DateTime.now())],
            )
          else
            b,
      ],
    );
  }

  /// FR-BUS-017 – Edit user role / activate / deactivate / remove
  Future<void> updateTeamMemberRole(String businessId, String memberId, TeamRole role) async {
    _mutateTeam(businessId, memberId, (m) => m.copyWith(role: role));
  }

  Future<void> toggleTeamMemberActive(String businessId, String memberId) async {
    _mutateTeam(businessId, memberId, (m) => m.copyWith(isActive: !m.isActive));
  }

  Future<void> removeTeamMember(String businessId, String memberId) async {
    state = state.copyWith(
      businesses: [
        for (final b in state.businesses)
          if (b.id == businessId)
            b.copyWith(team: b.team.where((m) => m.id != memberId).toList())
          else
            b,
      ],
    );
  }

  void _mutateTeam(String businessId, String memberId, TeamMember Function(TeamMember) update) {
    state = state.copyWith(
      businesses: [
        for (final b in state.businesses)
          if (b.id == businessId)
            b.copyWith(team: [for (final m in b.team) if (m.id == memberId) update(m) else m])
          else
            b,
      ],
    );
  }

  /// FR-BUS-020 – update business preferences
  Future<void> updatePreferences(String businessId, BusinessPreferences prefs) async {
    state = state.copyWith(
      businesses: [
        for (final b in state.businesses)
          if (b.id == businessId) b.copyWith(preferences: prefs) else b,
      ],
    );
  }

  /// FR-BUS-019 – Manual backup trigger (frontend simulates the action)
  Future<void> triggerBackup(String businessId) async {
    await Future.delayed(const Duration(seconds: 1));
    state = state.copyWith(
      businesses: [
        for (final b in state.businesses)
          if (b.id == businessId)
            b.copyWith(auditLog: [...b.auditLog, AuditLogEntry(action: 'Manual backup completed', userName: 'You', timestamp: DateTime.now())])
          else
            b,
      ],
    );
  }
}

final businessProvider = StateNotifierProvider<BusinessNotifier, BusinessState>((ref) {
  return BusinessNotifier();
});

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}