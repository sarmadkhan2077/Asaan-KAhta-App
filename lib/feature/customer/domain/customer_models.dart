import '../../ledger/ledger_models.dart';

/// FR-CUST-017 – Customer statuses
enum CustomerStatus { active, inactive, blocked }

extension CustomerStatusX on CustomerStatus {
  String get label => switch (this) {
    CustomerStatus.active => 'Active',
    CustomerStatus.inactive => 'Inactive',
    CustomerStatus.blocked => 'Blocked',
  };
}

/// FR-CUST-001 – Customer profile. Fields match the SRS input list
/// exactly (Name, Mobile, WhatsApp, Email, Address, City, Type,
/// Credit Limit, Opening Balance, Notes) plus fields populated by the
/// system afterward (id, balance, totals, dates, tags, favorite flag).
class Customer {
  final String id; // FR-CUST-001 step 3: unique Customer ID
  final String name;
  final String mobile;
  final String? whatsapp;
  final String? email;
  final String address;
  final String city;
  final String customerType; // e.g. Retail, Wholesale, Distributor
  final double creditLimit; // FR-CUST-011
  final double openingBalance;
  final String? notes; // FR-CUST-012
  final List<String> tags; // FR-CUST-016
  final CustomerStatus status; // FR-CUST-017
  final bool isFavorite; // FR-CUST-018
  final double currentBalance; // FR-CUST-010 (derived, but stored for mock data)
  final double totalPurchases;
  final double totalPayments;
  final DateTime? lastTransactionDate;
  final DateTime createdDate;
  final List<LedgerEntry> ledger; // FR-CUST-005
  final List<ActivityLogEntry> activity; // FR-CUST-015

  const Customer({
    required this.id,
    required this.name,
    required this.mobile,
    this.whatsapp,
    this.email,
    required this.address,
    required this.city,
    required this.customerType,
    required this.creditLimit,
    required this.openingBalance,
    this.notes,
    this.tags = const [],
    this.status = CustomerStatus.active,
    this.isFavorite = false,
    required this.currentBalance,
    required this.totalPurchases,
    required this.totalPayments,
    this.lastTransactionDate,
    required this.createdDate,
    this.ledger = const [],
    this.activity = const [],
  });

  Customer copyWith({
    String? name,
    String? mobile,
    String? whatsapp,
    String? email,
    String? address,
    String? city,
    String? customerType,
    double? creditLimit,
    String? notes,
    List<String>? tags,
    CustomerStatus? status,
    bool? isFavorite,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      whatsapp: whatsapp ?? this.whatsapp,
      email: email ?? this.email,
      address: address ?? this.address,
      city: city ?? this.city,
      customerType: customerType ?? this.customerType,
      creditLimit: creditLimit ?? this.creditLimit,
      openingBalance: openingBalance,
      notes: notes ?? this.notes,
      tags: tags ?? this.tags,
      status: status ?? this.status,
      isFavorite: isFavorite ?? this.isFavorite,
      currentBalance: currentBalance,
      totalPurchases: totalPurchases,
      totalPayments: totalPayments,
      lastTransactionDate: lastTransactionDate,
      createdDate: createdDate,
      ledger: ledger,
      activity: activity,
    );
  }
}