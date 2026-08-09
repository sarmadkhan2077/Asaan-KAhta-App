import '../../feature/ledger/ledger_models.dart';

/// Supplier statuses (mirrors Customer's Active/Inactive/Blocked pattern)
enum SupplierStatus { active, inactive, blocked }

extension SupplierStatusX on SupplierStatus {
  String get label => switch (this) {
    SupplierStatus.active => 'Active',
    SupplierStatus.inactive => 'Inactive',
    SupplierStatus.blocked => 'Blocked',
  };
}

/// FR-SUP-001 – Supplier profile. Fields match the SRS input list:
/// Name, Company, Mobile, WhatsApp, Email, Address, City, Category,
/// Opening Balance, Notes — plus system-managed fields.
class Supplier {
  final String id; // FR-SUP-001 step 2: unique Supplier ID
  final String name;
  final String? companyName;
  final String mobile;
  final String? whatsapp;
  final String? email;
  final String address;
  final String city;
  final String category; // Supplier Category
  final double openingBalance;
  final String? notes;
  final SupplierStatus status;
  final double outstandingBalance; // FR-SUP-010 (payable balance)
  final double totalPurchases;
  final double totalPayments;
  final DateTime? lastPurchaseDate;
  final DateTime createdDate;
  final List<LedgerEntry> ledger; // FR-SUP-005
  final List<ActivityLogEntry> activity;

  const Supplier({
    required this.id,
    required this.name,
    this.companyName,
    required this.mobile,
    this.whatsapp,
    this.email,
    required this.address,
    required this.city,
    required this.category,
    required this.openingBalance,
    this.notes,
    this.status = SupplierStatus.active,
    required this.outstandingBalance,
    required this.totalPurchases,
    required this.totalPayments,
    this.lastPurchaseDate,
    required this.createdDate,
    this.ledger = const [],
    this.activity = const [],
  });

  Supplier copyWith({
    String? name,
    String? companyName,
    String? mobile,
    String? whatsapp,
    String? email,
    String? address,
    String? city,
    String? category,
    String? notes,
    SupplierStatus? status,
  }) {
    return Supplier(
      id: id,
      name: name ?? this.name,
      companyName: companyName ?? this.companyName,
      mobile: mobile ?? this.mobile,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      address: address ?? this.address,
      city: city ?? this.city,
      category: category ?? this.category,
      openingBalance: openingBalance,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      outstandingBalance: outstandingBalance,
      totalPurchases: totalPurchases,
      totalPayments: totalPayments,
      lastPurchaseDate: lastPurchaseDate,
      createdDate: createdDate,
      ledger: ledger,
      activity: activity,
    );
  }
}