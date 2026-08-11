/// FR-BANK-024 – Bank Account statuses
enum BankAccountStatus { active, inactive, frozen, closed }

extension BankAccountStatusX on BankAccountStatus {
  String get label => switch (this) {
    BankAccountStatus.active => 'Active',
    BankAccountStatus.inactive => 'Inactive',
    BankAccountStatus.frozen => 'Frozen',
    BankAccountStatus.closed => 'Closed',
  };

  /// FR-BANK-024 – Inactive/Frozen/Closed accounts block new transactions.
  bool get allowsTransactions => this == BankAccountStatus.active;
}

/// FR-BANK-013 – Cheque statuses
enum ChequeStatus { issued, cleared, bounced, cancelled }

extension ChequeStatusX on ChequeStatus {
  String get label => switch (this) {
    ChequeStatus.issued => 'Issued',
    ChequeStatus.cleared => 'Cleared',
    ChequeStatus.bounced => 'Bounced',
    ChequeStatus.cancelled => 'Cancelled',
  };
}

/// FR-BANK-005/006/009/014/015 – every kind of bank transaction.
enum BankTransactionType { deposit, withdrawal, transferIn, transferOut, charge, interest }

extension BankTransactionTypeX on BankTransactionType {
  String get label => switch (this) {
    BankTransactionType.deposit => 'Deposit',
    BankTransactionType.withdrawal => 'Withdrawal',
    BankTransactionType.transferIn => 'Transfer In',
    BankTransactionType.transferOut => 'Transfer Out',
    BankTransactionType.charge => 'Bank Charge',
    BankTransactionType.interest => 'Interest Income',
  };

  bool get isInflow => switch (this) {
    BankTransactionType.deposit => true,
    BankTransactionType.withdrawal => false,
    BankTransactionType.transferIn => true,
    BankTransactionType.transferOut => false,
    BankTransactionType.charge => false,
    BankTransactionType.interest => true,
  };
}

/// FR-BANK-001 – a bank account. Note [accountNumber] is stored in
/// full but [maskedAccountNumber] is what FR-BANK-004 requires the UI
/// to display (all but the last 4 digits hidden).
class BankAccount {
  final String id; // FR-BANK-001: unique Bank Account ID
  final String bankName;
  final String accountName;
  final String accountNumber;
  final String? iban;
  final String branchName;
  final String? branchCode;
  final String currency; // FR-BANK-021
  final double openingBalance;
  final double currentBalance;
  final BankAccountStatus status;
  final DateTime? lastTransactionDate;
  final DateTime createdDate;

  const BankAccount({
    required this.id,
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
    this.iban,
    required this.branchName,
    this.branchCode,
    required this.currency,
    required this.openingBalance,
    required this.currentBalance,
    this.status = BankAccountStatus.active,
    this.lastTransactionDate,
    required this.createdDate,
  });

  String get maskedAccountNumber {
    if (accountNumber.length <= 4) return accountNumber;
    return '••••${accountNumber.substring(accountNumber.length - 4)}';
  }

  BankAccount copyWith({
    String? bankName,
    String? accountName,
    String? branchName,
    BankAccountStatus? status,
    double? currentBalance,
    DateTime? lastTransactionDate,
  }) {
    return BankAccount(
      id: id,
      bankName: bankName ?? this.bankName,
      accountName: accountName ?? this.accountName,
      accountNumber: accountNumber,
      iban: iban,
      branchName: branchName ?? this.branchName,
      branchCode: branchCode,
      currency: currency,
      openingBalance: openingBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      status: status ?? this.status,
      lastTransactionDate: lastTransactionDate ?? this.lastTransactionDate,
      createdDate: createdDate,
    );
  }
}

/// FR-BANK-005/006/009/013/014/015 – a single bank transaction.
class BankTransaction {
  final String id;
  final String accountId;
  final BankTransactionType type;
  final double amount;
  final DateTime date;
  final String description;
  final String? notes;
  final String? attachmentName;
  final String? chequeNumber; // FR-BANK-013
  final ChequeStatus? chequeStatus;
  final DateTime? chequeDueDate;
  final String? linkedAccountId; // for transfers: the other side
  final double openingBalance;
  final double closingBalance;
  final String createdBy;
  final DateTime createdAt;
  final List<String> editHistory;
  final bool isSynced;

  const BankTransaction({
    required this.id,
    required this.accountId,
    required this.type,
    required this.amount,
    required this.date,
    required this.description,
    this.notes,
    this.attachmentName,
    this.chequeNumber,
    this.chequeStatus,
    this.chequeDueDate,
    this.linkedAccountId,
    required this.openingBalance,
    required this.closingBalance,
    required this.createdBy,
    required this.createdAt,
    this.editHistory = const [],
    this.isSynced = true,
  });

  BankTransaction copyWith({
    double? amount,
    DateTime? date,
    String? description,
    String? notes,
    ChequeStatus? chequeStatus,
    double? openingBalance,
    double? closingBalance,
    List<String>? editHistory,
  }) {
    return BankTransaction(
      id: id,
      accountId: accountId,
      type: type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      attachmentName: attachmentName,
      chequeNumber: chequeNumber,
      chequeStatus: chequeStatus ?? this.chequeStatus,
      chequeDueDate: chequeDueDate,
      linkedAccountId: linkedAccountId,
      openingBalance: openingBalance ?? this.openingBalance,
      closingBalance: closingBalance ?? this.closingBalance,
      createdBy: createdBy,
      createdAt: createdAt,
      editHistory: editHistory ?? this.editHistory,
      isSynced: isSynced,
    );
  }
}

/// FR-BANK-023 – Audit Log entry
class BankAuditEntry {
  final String action;
  final String userName;
  final DateTime timestamp;
  const BankAuditEntry({required this.action, required this.userName, required this.timestamp});
}

const kBankNames = ['HBL', 'UBL', 'MCB', 'Meezan Bank', 'Allied Bank', 'Bank Alfalah', 'Standard Chartered', 'Other'];