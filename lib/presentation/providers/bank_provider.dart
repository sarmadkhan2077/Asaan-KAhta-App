import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/bankbook/bank_models.dart';

class BankState {
  final List<BankAccount> accounts;
  final List<BankTransaction> transactions;
  final List<BankAuditEntry> auditLog;
  final bool isLoading;
  final String searchQuery; // FR-BANK-011
  final String? filterAccountId; // FR-BANK-012
  final BankTransactionType? filterType;

  const BankState({
    this.accounts = const [],
    this.transactions = const [],
    this.auditLog = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filterAccountId,
    this.filterType,
  });

  BankState copyWith({
    List<BankAccount>? accounts,
    List<BankTransaction>? transactions,
    List<BankAuditEntry>? auditLog,
    bool? isLoading,
    String? searchQuery,
    String? filterAccountId,
    bool clearAccountFilter = false,
    BankTransactionType? filterType,
    bool clearTypeFilter = false,
  }) {
    return BankState(
      accounts: accounts ?? this.accounts,
      transactions: transactions ?? this.transactions,
      auditLog: auditLog ?? this.auditLog,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filterAccountId: clearAccountFilter ? null : (filterAccountId ?? this.filterAccountId),
      filterType: clearTypeFilter ? null : (filterType ?? this.filterType),
    );
  }

  double get totalBankBalance => accounts.fold(0, (sum, a) => sum + a.currentBalance);

  List<BankTransaction> transactionsFor(String accountId) =>
      transactions.where((t) => t.accountId == accountId).toList()..sort((a, b) => b.date.compareTo(a.date));

  List<BankTransaction> get visibleTransactions {
    var list = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((t) =>
      t.id.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          t.amount.toString().contains(q)).toList();
    }
    if (filterAccountId != null) {
      list = list.where((t) => t.accountId == filterAccountId).toList();
    }
    if (filterType != null) {
      list = list.where((t) => t.type == filterType).toList();
    }
    return list;
  }
}

/// The Bank Book engine. Mirrors CashNotifier's structure but keeps a
/// running balance PER ACCOUNT (like Khata keeps one per party) since
/// a business can have multiple bank accounts (FR-BANK-001, 021).
class BankNotifier extends StateNotifier<BankState> {
  BankNotifier() : super(const BankState()) {
    // Start with no bank accounts; real accounts should be loaded from the backend.
    state = state.copyWith(isLoading: false);
  }

  int _nextAccountId = 302;
  int _nextTxnId = 4005;

  Future<void> _loadMockData() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();

    final account1 = BankAccount(
      id: 'BANK-301',
      bankName: 'HBL',
      accountName: 'My Store - Current Account',
      accountNumber: '01234567890123',
      iban: 'PK36HABB0001234567890123',
      branchName: 'Anarkali Branch',
      currency: 'PKR',
      openingBalance: 500000,
      currentBalance: 890400,
      status: BankAccountStatus.active,
      lastTransactionDate: now.subtract(const Duration(hours: 4)),
      createdDate: now.subtract(const Duration(days: 300)),
    );

    state = state.copyWith(isLoading: false, accounts: [account1]);

    await recordDeposit(
      accountId: account1.id, category: 'Customer Payment', amount: 350000,
      date: now.subtract(const Duration(days: 20)), description: 'Bulk deposit from wholesale customers',
      createdBy: 'Ahmed Raza',
    );
    await recordWithdrawal(
      accountId: account1.id, amount: 40000, date: now.subtract(const Duration(hours: 4)),
      description: 'Salary payment - Sales team', createdBy: 'Ahmed Raza',
    );
  }

  double _latestBalance(String accountId) {
    final txns = state.transactions.where((t) => t.accountId == accountId).toList();
    if (txns.isEmpty) return state.accounts.firstWhere((a) => a.id == accountId).openingBalance;
    txns.sort((a, b) => a.date.compareTo(b.date));
    return txns.last.closingBalance;
  }

  /// FR-BANK-001 – Add Bank Account
  Future<void> addAccount(BankAccount draft) async {
    final id = 'BANK-${_nextAccountId++}';
    final account = BankAccount(
      id: id, bankName: draft.bankName, accountName: draft.accountName, accountNumber: draft.accountNumber,
      iban: draft.iban, branchName: draft.branchName, branchCode: draft.branchCode, currency: draft.currency,
      openingBalance: draft.openingBalance, currentBalance: draft.openingBalance, status: BankAccountStatus.active,
      createdDate: DateTime.now(),
    );
    state = state.copyWith(
      accounts: [...state.accounts, account],
      auditLog: [...state.auditLog, BankAuditEntry(action: 'Bank account created: ${account.bankName} (${account.maskedAccountNumber})', userName: 'You', timestamp: DateTime.now())],
    );
  }

  /// FR-BANK-002 – Edit Bank Account
  Future<void> updateAccount(BankAccount updated) async {
    state = state.copyWith(accounts: [for (final a in state.accounts) if (a.id == updated.id) updated else a]);
  }

  /// FR-BANK-003 – Archive Account (blocked if transactions exist —
  /// screen enforces recommending archive instead of delete)
  Future<void> archiveAccount(String accountId) async {
    state = state.copyWith(
      accounts: [for (final a in state.accounts) if (a.id == accountId) a.copyWith(status: BankAccountStatus.inactive) else a],
      auditLog: [...state.auditLog, BankAuditEntry(action: 'Account $accountId archived', userName: 'You', timestamp: DateTime.now())],
    );
  }

  BankTransaction _buildTxn({
    required String accountId, required BankTransactionType type, required double amount, required DateTime date,
    required String description, required String createdBy, String? notes, String? chequeNumber,
    ChequeStatus? chequeStatus, DateTime? chequeDueDate, String? linkedAccountId,
  }) {
    final id = 'BNKTXN-${_nextTxnId++}';
    final opening = _latestBalance(accountId);
    final closing = type.isInflow ? opening + amount : opening - amount;
    return BankTransaction(
      id: id, accountId: accountId, type: type, amount: amount, date: date, description: description,
      notes: notes, chequeNumber: chequeNumber, chequeStatus: chequeStatus, chequeDueDate: chequeDueDate,
      linkedAccountId: linkedAccountId, openingBalance: opening, closingBalance: closing,
      createdBy: createdBy, createdAt: DateTime.now(),
    );
  }

  void _applyTxn(BankTransaction txn) {
    state = state.copyWith(
      transactions: [...state.transactions, txn],
      accounts: [
        for (final a in state.accounts)
          if (a.id == txn.accountId) a.copyWith(currentBalance: txn.closingBalance, lastTransactionDate: txn.date) else a,
      ],
      auditLog: [...state.auditLog, BankAuditEntry(action: '${txn.type.label} of Rs. ${txn.amount} on ${txn.accountId}', userName: txn.createdBy, timestamp: DateTime.now())],
    );
  }

  /// FR-BANK-005 – Record Deposit
  Future<void> recordDeposit({required String accountId, required String category, required double amount, required DateTime date, required String description, String? notes, required String createdBy}) async {
    _applyTxn(_buildTxn(accountId: accountId, type: BankTransactionType.deposit, amount: amount, date: date, description: description, notes: notes, createdBy: createdBy));
  }

  /// FR-BANK-006 – Record Withdrawal (blocked if insufficient balance)
  Future<bool> recordWithdrawal({required String accountId, required double amount, required DateTime date, required String description, String? notes, required String createdBy}) async {
    if (_latestBalance(accountId) < amount) return false; // Exception Handling: Insufficient Balance
    _applyTxn(_buildTxn(accountId: accountId, type: BankTransactionType.withdrawal, amount: amount, date: date, description: description, notes: notes, createdBy: createdBy));
    return true;
  }

  /// FR-BANK-014 – Bank Charges
  Future<void> recordCharge({required String accountId, required double amount, required String description, required String createdBy}) async {
    _applyTxn(_buildTxn(accountId: accountId, type: BankTransactionType.charge, amount: amount, date: DateTime.now(), description: description, createdBy: createdBy));
  }

  /// FR-BANK-015 – Interest Income
  Future<void> recordInterest({required String accountId, required double amount, required String description, required String createdBy}) async {
    _applyTxn(_buildTxn(accountId: accountId, type: BankTransactionType.interest, amount: amount, date: DateTime.now(), description: description, createdBy: createdBy));
  }

  /// FR-BANK-009 – Bank-to-Bank Transfer. Business Rule 5: "Transfers
  /// shall create linked records in both source and destination
  /// accounts" — that's why this writes TWO transactions, each
  /// referencing the other via [linkedAccountId].
  Future<bool> transferBetweenAccounts({required String fromAccountId, required String toAccountId, required double amount, required DateTime date, required String description, required String createdBy}) async {
    if (_latestBalance(fromAccountId) < amount) return false;
    _applyTxn(_buildTxn(accountId: fromAccountId, type: BankTransactionType.transferOut, amount: amount, date: date, description: description, createdBy: createdBy, linkedAccountId: toAccountId));
    _applyTxn(_buildTxn(accountId: toAccountId, type: BankTransactionType.transferIn, amount: amount, date: date, description: description, createdBy: createdBy, linkedAccountId: fromAccountId));
    return true;
  }

  /// FR-BANK-007/008 – Cash<->Bank transfer, BANK SIDE ONLY. The Cash
  /// Book side is applied by the screen calling cashProvider directly
  /// — this method is the seam the Cash Transfer screen calls into.
  Future<void> receiveCashTransfer({required String accountId, required double amount, required DateTime date, required String createdBy}) async {
    _applyTxn(_buildTxn(accountId: accountId, type: BankTransactionType.deposit, amount: amount, date: date, description: 'Cash deposited to bank', createdBy: createdBy));
  }

  Future<bool> sendCashTransfer({required String accountId, required double amount, required DateTime date, required String createdBy}) async {
    if (_latestBalance(accountId) < amount) return false;
    _applyTxn(_buildTxn(accountId: accountId, type: BankTransactionType.withdrawal, amount: amount, date: date, description: 'Cash withdrawn from bank', createdBy: createdBy));
    return true;
  }

  /// FR-BANK-013 – record a cheque-backed transaction
  Future<void> recordCheque({
    required String accountId, required bool isIncoming, required double amount, required String chequeNumber,
    required DateTime issueDate, required DateTime dueDate, required String description, required String createdBy,
  }) async {
    _applyTxn(_buildTxn(
      accountId: accountId, type: isIncoming ? BankTransactionType.deposit : BankTransactionType.withdrawal,
      amount: amount, date: issueDate, description: description, createdBy: createdBy,
      chequeNumber: chequeNumber, chequeStatus: ChequeStatus.issued, chequeDueDate: dueDate,
    ));
  }

  /// FR-BANK-013 – update cheque status (Issued -> Cleared/Bounced/Cancelled)
  Future<void> updateChequeStatus(String transactionId, ChequeStatus status) async {
    state = state.copyWith(
      transactions: [for (final t in state.transactions) if (t.id == transactionId) t.copyWith(chequeStatus: status) else t],
      auditLog: [...state.auditLog, BankAuditEntry(action: 'Cheque $transactionId marked ${status.label}', userName: 'You', timestamp: DateTime.now())],
    );
  }

  /// FR-BANK-016 – Bank Reconciliation (does not alter original
  /// transactions — Business Rule 6 — only records the comparison)
  Future<double> reconcile({required String accountId, required double statementBalance, required String userName}) async {
    final systemBalance = _latestBalance(accountId);
    final difference = statementBalance - systemBalance;
    state = state.copyWith(
      auditLog: [...state.auditLog, BankAuditEntry(action: 'Reconciled $accountId (variance: Rs. $difference)', userName: userName, timestamp: DateTime.now())],
    );
    return difference;
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void setAccountFilter(String? id) => id == null ? state = state.copyWith(clearAccountFilter: true) : state = state.copyWith(filterAccountId: id);
  void setTypeFilter(BankTransactionType? type) => type == null ? state = state.copyWith(clearTypeFilter: true) : state = state.copyWith(filterType: type);
}

final bankProvider = StateNotifierProvider<BankNotifier, BankState>((ref) {
  return BankNotifier();
});