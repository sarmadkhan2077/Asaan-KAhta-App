/// FR-CASH-007 – predefined categories. Users may also add custom
/// ones (kept as plain strings, not an enum, so "add custom category"
/// is just appending to this list rather than needing a schema change).
const kCashIncomeCategories = ['Sales', 'Customer Payment', 'Capital', 'Loan', 'Other Income'];
const kCashExpenseCategories = [
  'Rent', 'Salary', 'Utilities', 'Marketing', 'Fuel',
  'Office Supplies', 'Maintenance', 'Miscellaneous',
];

/// FR-CASH-001/002/008/022 – every kind of entry the Cash Book handles.
enum CashTransactionType { income, expense, transferToBank, transferFromBank, adjustment }

extension CashTransactionTypeX on CashTransactionType {
  String get label => switch (this) {
    CashTransactionType.income => 'Cash Income',
    CashTransactionType.expense => 'Cash Expense',
    CashTransactionType.transferToBank => 'Transfer to Bank',
    CashTransactionType.transferFromBank => 'Transfer from Bank',
    CashTransactionType.adjustment => 'Cash Adjustment',
  };

  /// FR-CASH-003 – whether this type adds to or subtracts from the
  /// cash balance. transferFromBank brings cash IN; transferToBank
  /// sends cash OUT (to the bank side).
  bool get isInflow => switch (this) {
    CashTransactionType.income => true,
    CashTransactionType.expense => false,
    CashTransactionType.transferToBank => false,
    CashTransactionType.transferFromBank => true,
    CashTransactionType.adjustment => true, // sign is applied via signed amount at call site
  };
}

/// FR-CASH-001 (Income) + FR-CASH-002 (Expense), unified into one
/// record type differentiated by [type] and [category] — same pattern
/// used for Khata's 7 transaction types.
class CashTransaction {
  final String id; // FR-CASH-004: unique Transaction ID
  final CashTransactionType type;
  final String category;
  final double amount;
  final DateTime date;
  final String description;
  final String? partyName; // FR-CASH-001: Customer (Optional)
  final String? notes;
  final String? reason; // required for adjustments
  final String? attachmentName;
  final double openingBalance;
  final double closingBalance;
  final String createdBy;
  final DateTime createdAt;
  final List<String> editHistory;
  final bool isSynced;
  final bool isLocked; // FR-CASH-024: locked once part of a Daily Closing

  const CashTransaction({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.date,
    required this.description,
    this.partyName,
    this.notes,
    this.reason,
    this.attachmentName,
    required this.openingBalance,
    required this.closingBalance,
    required this.createdBy,
    required this.createdAt,
    this.editHistory = const [],
    this.isSynced = true,
    this.isLocked = false,
  });

  CashTransaction copyWith({
    String? category,
    double? amount,
    DateTime? date,
    String? description,
    String? notes,
    double? openingBalance,
    double? closingBalance,
    List<String>? editHistory,
  }) {
    return CashTransaction(
      id: id,
      type: type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
      partyName: partyName,
      notes: notes ?? this.notes,
      reason: reason,
      attachmentName: attachmentName,
      openingBalance: openingBalance ?? this.openingBalance,
      closingBalance: closingBalance ?? this.closingBalance,
      createdBy: createdBy,
      createdAt: createdAt,
      editHistory: editHistory ?? this.editHistory,
      isSynced: isSynced,
      isLocked: isLocked,
    );
  }
}

/// FR-CASH-024 – Daily Closing record. Once created, transactions
/// dated that day become [CashTransaction.isLocked] = true.
class DailyClosing {
  final DateTime date;
  final double openingBalance;
  final double totalIncome;
  final double totalExpenses;
  final double closingBalance;
  final double? physicalCount; // from reconciliation, if done
  final double? difference;
  final String closedBy;
  final DateTime closedAt;

  const DailyClosing({
    required this.date,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpenses,
    required this.closingBalance,
    this.physicalCount,
    this.difference,
    required this.closedBy,
    required this.closedAt,
  });
}

/// FR-CASH-020 – Audit Log entry
class CashAuditEntry {
  final String action;
  final String userName;
  final DateTime timestamp;
  const CashAuditEntry({required this.action, required this.userName, required this.timestamp});
}