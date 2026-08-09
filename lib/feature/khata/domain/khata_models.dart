/// FR-LEDGER-001 – the 7 transaction types the SRS defines. Kept as
/// its own enum (separate from shared/ledger_models.dart's simpler
/// LedgerEntryType credit/debit) because the Khata module needs the
/// full business meaning, not just the accounting direction.
enum KhataTransactionType {
  credit, // goods/services given on credit (increases what party owes)
  debit, // a debit adjustment against the party
  paymentReceived, // from a customer
  paymentMade, // to a supplier
  adjustment, // correction / write-off / rounding
  discount,
  returnItem, // goods returned
}

extension KhataTransactionTypeX on KhataTransactionType {
  String get label => switch (this) {
    KhataTransactionType.credit => 'Credit (Sale on Account)',
    KhataTransactionType.debit => 'Debit',
    KhataTransactionType.paymentReceived => 'Payment Received',
    KhataTransactionType.paymentMade => 'Payment Made',
    KhataTransactionType.adjustment => 'Adjustment',
    KhataTransactionType.discount => 'Discount',
    KhataTransactionType.returnItem => 'Return',
  };

  /// Determines whether this transaction type INCREASES the party's
  /// outstanding balance (a debit to their account) or DECREASES it
  /// (a credit to their account). This mapping is the accounting core
  /// of FR-LEDGER-002 (Automatic Balance Calculation).
  bool get increasesBalance => switch (this) {
    KhataTransactionType.credit => true,
    KhataTransactionType.debit => true,
    KhataTransactionType.paymentReceived => false,
    KhataTransactionType.paymentMade => false,
    KhataTransactionType.adjustment => false, // treated as reducing unless entered negative
    KhataTransactionType.discount => false,
    KhataTransactionType.returnItem => false,
  };

  /// FR-LEDGER-017 – only Adjustment requires a mandatory reason field.
  bool get requiresReason => this == KhataTransactionType.adjustment;
}

enum PartyType { customer, supplier }

extension PartyTypeX on PartyType {
  String get label => this == PartyType.customer ? 'Customer' : 'Supplier';
}

/// FR-LEDGER-001 – a single unified ledger transaction. This is the
/// central record of the whole module: every screen either creates,
/// edits, filters, or displays a list of these.
class KhataEntry {
  final String id; // FR-LEDGER-001 / Business Rule 3: unique Transaction ID
  final String partyId;
  final String partyName;
  final PartyType partyType;
  final KhataTransactionType type;
  final double amount;
  final DateTime date;
  final String description;
  final String? notes; // FR-LEDGER-012
  final String? reason; // FR-LEDGER-017 – required for Adjustment
  final String? attachmentName; // FR-LEDGER-013
  final double openingBalance; // FR-LEDGER-002
  final double closingBalance; // FR-LEDGER-002
  final String createdBy;
  final DateTime createdAt;
  final List<String> editHistory; // FR-LEDGER-004 – "record edit history"
  final bool isSynced; // FR-LEDGER-021 – offline-first indicator

  const KhataEntry({
    required this.id,
    required this.partyId,
    required this.partyName,
    required this.partyType,
    required this.type,
    required this.amount,
    required this.date,
    required this.description,
    this.notes,
    this.reason,
    this.attachmentName,
    required this.openingBalance,
    required this.closingBalance,
    required this.createdBy,
    required this.createdAt,
    this.editHistory = const [],
    this.isSynced = true,
  });

  KhataEntry copyWith({
    KhataTransactionType? type,
    double? amount,
    DateTime? date,
    String? description,
    String? notes,
    String? reason,
    double? openingBalance,
    double? closingBalance,
    List<String>? editHistory,
    bool? isSynced,
  }) {
    return KhataEntry(
      id: id,
      partyId: partyId,
      partyName: partyName,
      partyType: partyType,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      reason: reason ?? this.reason,
      attachmentName: attachmentName,
      openingBalance: openingBalance ?? this.openingBalance,
      closingBalance: closingBalance ?? this.closingBalance,
      createdBy: createdBy,
      createdAt: createdAt,
      editHistory: editHistory ?? this.editHistory,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

/// FR-LEDGER-024 – Audit Log entry specific to Khata actions.
class KhataAuditEntry {
  final String action; // e.g. "Created entry TXN-2004", "Edited TXN-2001"
  final String userId;
  final String businessId;
  final DateTime timestamp;

  const KhataAuditEntry({
    required this.action,
    required this.userId,
    required this.businessId,
    required this.timestamp,
  });
}