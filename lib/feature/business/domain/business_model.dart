/// FR-BUS-013 – Business Status
enum BusinessStatus { active, suspended, archived }

extension BusinessStatusX on BusinessStatus {
  String get label => switch (this) {
    BusinessStatus.active => 'Active',
    BusinessStatus.suspended => 'Suspended',
    BusinessStatus.archived => 'Archived',
  };
}

/// FR-BUS-016 – Roles available when inviting a team member.
/// Reused by the Dashboard's role-based visibility (dashboard_provider.dart)
/// so both modules speak the same role vocabulary.
enum TeamRole { owner, manager, accountant, cashier, inventoryStaff, salesStaff, viewer }

extension TeamRoleX on TeamRole {
  String get label => switch (this) {
    TeamRole.owner => 'Business Owner',
    TeamRole.manager => 'Manager',
    TeamRole.accountant => 'Accountant',
    TeamRole.cashier => 'Cashier',
    TeamRole.inventoryStaff => 'Inventory Staff',
    TeamRole.salesStaff => 'Sales Staff',
    TeamRole.viewer => 'Viewer',
  };
}

/// FR-BUS-016 / FR-BUS-017 – a staff member with access to a business.
class TeamMember {
  final String id;
  final String name;
  final String email;
  final TeamRole role;
  final bool isActive;
  final bool isPending; // invitation not yet accepted
  final DateTime invitedDate;

  const TeamMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.isActive = true,
    this.isPending = false,
    required this.invitedDate,
  });

  TeamMember copyWith({TeamRole? role, bool? isActive, bool? isPending}) {
    return TeamMember(
      id: id,
      name: name,
      email: email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      isPending: isPending ?? this.isPending,
      invitedDate: invitedDate,
    );
  }
}

/// FR-BUS-021 – Business Audit Log entry
class AuditLogEntry {
  final String action;
  final String userName;
  final DateTime timestamp;
  final String device;

  const AuditLogEntry({
    required this.action,
    required this.userName,
    required this.timestamp,
    this.device = 'Mobile App',
  });
}

/// FR-BUS-020 – Business Preferences
class BusinessPreferences {
  final String invoiceTemplate;
  final String numberFormat; // e.g. "1,234.56" vs "1.234,56"
  final String dateFormat; // e.g. "DD/MM/YYYY"
  final String timeFormat; // 12h / 24h
  final String theme; // Light/Dark/System
  final String defaultPaymentMethod;

  const BusinessPreferences({
    this.invoiceTemplate = 'Classic',
    this.numberFormat = '1,234.56',
    this.dateFormat = 'DD/MM/YYYY',
    this.timeFormat = '12-hour',
    this.theme = 'System',
    this.defaultPaymentMethod = 'Cash',
  });

  BusinessPreferences copyWith({
    String? invoiceTemplate,
    String? numberFormat,
    String? dateFormat,
    String? timeFormat,
    String? theme,
    String? defaultPaymentMethod,
  }) {
    return BusinessPreferences(
      invoiceTemplate: invoiceTemplate ?? this.invoiceTemplate,
      numberFormat: numberFormat ?? this.numberFormat,
      dateFormat: dateFormat ?? this.dateFormat,
      timeFormat: timeFormat ?? this.timeFormat,
      theme: theme ?? this.theme,
      defaultPaymentMethod: defaultPaymentMethod ?? this.defaultPaymentMethod,
    );
  }
}

/// FR-BUS-001 – Business profile. Field grouping in comments follows
/// the SRS sub-requirements exactly (Identity / Address / Contact /
/// Regional / Tax / Preferences) so each form section can be traced
/// back to its FR-BUS-xxx number.
class Business {
  final String id; // FR-BUS-001 step 4: unique Business ID
  final String name;
  final String businessType; // FR-BUS-008
  final String? logoUrl; // FR-BUS-002 / 005
  final String? description;

  // FR-BUS-006 – Address
  final String? buildingName;
  final String streetAddress;
  final String? area;
  final String city;
  final String? province;
  final String? postalCode;
  final String country;

  // FR-BUS-007 – Contact
  final String phone;
  final String? whatsapp;
  final String email;
  final String? website;
  final String? facebook;
  final String? instagram;

  // Regional
  final String currency; // FR-BUS-009
  final String language; // FR-BUS-010
  final String timeZone; // FR-BUS-011

  // FR-BUS-012 – Tax
  final bool taxEnabled;
  final String? taxName;
  final double taxPercentage;
  final String? taxRegNumber;

  final BusinessStatus status; // FR-BUS-013
  final BusinessPreferences preferences; // FR-BUS-020
  final List<TeamMember> team; // FR-BUS-016 / 017
  final List<AuditLogEntry> auditLog; // FR-BUS-021
  final DateTime createdDate;

  const Business({
    required this.id,
    required this.name,
    required this.businessType,
    this.logoUrl,
    this.description,
    this.buildingName,
    required this.streetAddress,
    this.area,
    required this.city,
    this.province,
    this.postalCode,
    required this.country,
    required this.phone,
    this.whatsapp,
    required this.email,
    this.website,
    this.facebook,
    this.instagram,
    required this.currency,
    required this.language,
    required this.timeZone,
    this.taxEnabled = false,
    this.taxName,
    this.taxPercentage = 0,
    this.taxRegNumber,
    this.status = BusinessStatus.active,
    this.preferences = const BusinessPreferences(),
    this.team = const [],
    this.auditLog = const [],
    required this.createdDate,
  });

  Business copyWith({
    String? name,
    String? businessType,
    String? logoUrl,
    String? description,
    String? streetAddress,
    String? city,
    String? country,
    String? phone,
    String? whatsapp,
    String? email,
    String? website,
    String? currency,
    String? language,
    String? timeZone,
    bool? taxEnabled,
    String? taxName,
    double? taxPercentage,
    String? taxRegNumber,
    BusinessStatus? status,
    BusinessPreferences? preferences,
    List<TeamMember>? team,
    List<AuditLogEntry>? auditLog,
  }) {
    return Business(
      id: id,
      name: name ?? this.name,
      businessType: businessType ?? this.businessType,
      logoUrl: logoUrl ?? this.logoUrl,
      description: description ?? this.description,
      buildingName: buildingName,
      streetAddress: streetAddress ?? this.streetAddress,
      area: area,
      city: city ?? this.city,
      province: province,
      postalCode: postalCode,
      country: country ?? this.country,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      website: website ?? this.website,
      facebook: facebook,
      instagram: instagram,
      currency: currency ?? this.currency,
      language: language ?? this.language,
      timeZone: timeZone ?? this.timeZone,
      taxEnabled: taxEnabled ?? this.taxEnabled,
      taxName: taxName ?? this.taxName,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      taxRegNumber: taxRegNumber ?? this.taxRegNumber,
      status: status ?? this.status,
      preferences: preferences ?? this.preferences,
      team: team ?? this.team,
      auditLog: auditLog ?? this.auditLog,
      createdDate: createdDate,
    );
  }
}

/// FR-BUS-008 – predefined business categories
const kBusinessTypes = [
  'Grocery Store', 'Medical Store', 'Clothing Store', 'Electronics Shop',
  'Restaurant', 'Café', 'Salon', 'Workshop', 'Wholesale Business',
  'Distributor', 'Service Provider', 'Freelancer', 'Other',
];

/// Common currencies for the picker (FR-BUS-009)
const kCurrencies = ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR'];