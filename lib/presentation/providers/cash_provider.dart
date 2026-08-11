import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/cashbook/cash_models.dart';

/// FR-CASH-012 – Filter Transactions
enum CashDateFilter { all, today, yesterday, thisWeek, thisMonth }

class CashFilters {
  final CashDateFilter dateFilter;
  final bool? isIncome; // true = Income, false = Expense, null = both
  final String? category;

  const CashFilters({this.dateFilter = CashDateFilter.all, this.isIncome, this.category});

  CashFilters copyWith({CashDateFilter? dateFilter, bool? isIncome, bool clearIncome = false, String? category, bool clearCategory = false}) {
    return CashFilters(
      dateFilter: dateFilter ?? this.dateFilter,
      isIncome: clearIncome ? null : (isIncome ?? this.isIncome),
      category: clearCategory ? null : (category ?? this.category),
    );
  }

  bool get isActive => dateFilter != CashDateFilter.all || isIncome != null || category != null;
}

class CashState {
  final List<CashTransaction> transactions;
  final List<DailyClosing> closings;
  final List<CashAuditEntry> auditLog;
  final bool isLoading;
  final String searchQuery; // FR-CASH-011
  final CashFilters filters;
  final double openingBalance; // FR-CASH-021
  final double? maxCashLimit; // FR-CASH-023
  final double? minCashThreshold;

  const CashState({
    this.transactions = const [],
    this.closings = const [],
    this.auditLog = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filters = const CashFilters(),
    this.openingBalance = 0,
    this.maxCashLimit,
    this.minCashThreshold,
  });

  CashState copyWith({
    List<CashTransaction>? transactions,
    List<DailyClosing>? closings,
    List<CashAuditEntry>? auditLog,
    bool? isLoading,
    String? searchQuery,
    CashFilters? filters,
    double? openingBalance,
    double? maxCashLimit,
    double? minCashThreshold,
  }) {
    return CashState(
      transactions: transactions ?? this.transactions,
      closings: closings ?? this.closings,
      auditLog: auditLog ?? this.auditLog,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
      openingBalance: openingBalance ?? this.openingBalance,
      maxCashLimit: maxCashLimit ?? this.maxCashLimit,
      minCashThreshold: minCashThreshold ?? this.minCashThreshold,
    );
  }

  /// FR-CASH-003 – current balance is always derived, never stored
  /// separately, so it can never drift out of sync with the ledger.
  double get currentBalance =>
      transactions.isEmpty ? openingBalance : transactions.reduce((a, b) => a.date.isAfter(b.date) ? a : b).closingBalance;

  /// FR-CASH-009 – Daily Cash Summary for "today"
  List<CashTransaction> get todayTransactions {
    final now = DateTime.now();
    return transactions.where((t) => t.date.year == now.year && t.date.month == now.month && t.date.day == now.day).toList();
  }

  double get todayIncome => todayTransactions.where((t) => t.type.isInflow).fold(0, (sum, t) => sum + t.amount);
  double get todayExpense => todayTransactions.where((t) => !t.type.isInflow).fold(0, (sum, t) => sum + t.amount);

  List<CashTransaction> get visibleTransactions {
    var list = [...transactions]..sort((a, b) => b.date.compareTo(a.date));

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((t) =>
      t.id.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          t.amount.toString().contains(q)).toList();
    }

    final now = DateTime.now();
    switch (filters.dateFilter) {
      case CashDateFilter.today:
        list = list.where((t) => _isSameDay(t.date, now)).toList();
        break;
      case CashDateFilter.yesterday:
        list = list.where((t) => _isSameDay(t.date, now.subtract(const Duration(days: 1)))).toList();
        break;
      case CashDateFilter.thisWeek:
        final weekStart = now.subtract(Duration(days: now.weekday - 1));
        list = list.where((t) => !t.date.isBefore(weekStart)).toList();
        break;
      case CashDateFilter.thisMonth:
        list = list.where((t) => t.date.year == now.year && t.date.month == now.month).toList();
        break;
      case CashDateFilter.all:
        break;
    }
    if (filters.isIncome != null) {
      list = list.where((t) => t.type.isInflow == filters.isIncome).toList();
    }
    if (filters.category != null) {
      list = list.where((t) => t.category == filters.category).toList();
    }
    return list;
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

/// The Cash Book engine. Frontend-only, mirrors KhataNotifier's
/// recalculation pattern (SRS Business Rule 3: "Cash balances shall be
/// recalculated immediately after transaction changes").
class CashNotifier extends StateNotifier<CashState> {
  CashNotifier() : super(const CashState()) {
    // Disable mock cash transactions; start with empty state until backend is used.
    state = state.copyWith(isLoading: false);
  }

  int _nextId = 3005;

  Future<void> _loadMockData() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();
    state = state.copyWith(
      isLoading: false,
      openingBalance: 50000,
      maxCashLimit: 200000,
      minCashThreshold: 10000,
    );

    await recordTransaction(
      type: CashTransactionType.income, category: 'Sales', amount: 45200,
      date: now.subtract(const Duration(hours: 6)), description: 'Daily cash sales',
      createdBy: 'Sara Khan',
    );
    await recordTransaction(
      type: CashTransactionType.expense, category: 'Rent', amount: 15000,
      date: now.subtract(const Duration(hours: 5)), description: 'Office rent - monthly',
      createdBy: 'Ahmed Raza',
    );
    await recordTransaction(
      type: CashTransactionType.income, category: 'Customer Payment', amount: 20000,
      date: now.subtract(const Duration(days: 1)), description: 'Payment from Bilal Traders', partyName: 'Bilal Traders',
      createdBy: 'Sara Khan',
    );
    await recordTransaction(
      type: CashTransactionType.expense, category: 'Fuel', amount: 3500,
      date: now.subtract(const Duration(days: 1, hours: 2)), description: 'Delivery van fuel',
      createdBy: 'Ahmed Raza',
    );
  }

  double get _latestBalance => state.transactions.isEmpty
      ? state.openingBalance
      : (state.transactions.toList()..sort((a, b) => a.date.compareTo(b.date))).last.closingBalance;

  /// FR-CASH-001/002 – Record Income / Expense (unified by type)
  /// FR-CASH-023 – checks min/max limits and (in a real app) would
  /// push a notification to Owner/Manager; here it's surfaced back to
  /// the caller via the returned bool so the screen can show a banner.
  Future<bool> recordTransaction({
    required CashTransactionType type,
    required String category,
    required double amount,
    required DateTime date,
    required String description,
    String? partyName,
    String? notes,
    String? reason,
    required String createdBy,
  }) async {
    final id = 'CASH-${_nextId++}';
    final opening = _latestBalance;
    final closing = type.isInflow ? opening + amount : opening - amount;

    final txn = CashTransaction(
      id: id, type: type, category: category, amount: amount, date: date,
      description: description, partyName: partyName, notes: notes, reason: reason,
      openingBalance: opening, closingBalance: closing, createdBy: createdBy, createdAt: DateTime.now(),
    );

    state = state.copyWith(
      transactions: [...state.transactions, txn],
      auditLog: [...state.auditLog, CashAuditEntry(action: 'Recorded ${type.label}: $category (Rs. $amount)', userName: createdBy, timestamp: DateTime.now())],
    );

    final withinLimits = (state.maxCashLimit == null || closing <= state.maxCashLimit!) &&
        (state.minCashThreshold == null || closing >= state.minCashThreshold!);
    return withinLimits;
  }

  /// FR-CASH-005 – Edit Transaction (blocked if locked by Daily Closing)
  Future<bool> editTransaction(String id, {
    String? category, double? amount, DateTime? date, String? description, String? notes,
    required String editedBy,
  }) async {
    final target = state.transactions.firstWhere((t) => t.id == id);
    if (target.isLocked) return false; // Business Rule 8

    final updated = target.copyWith(
      category: category, amount: amount, date: date, description: description, notes: notes,
      editHistory: [...target.editHistory, 'Edited by $editedBy on ${DateTime.now()}'],
    );
    final newList = [for (final t in state.transactions) if (t.id == id) updated else t];
    state = state.copyWith(
      transactions: _recalculateAll(newList),
      auditLog: [...state.auditLog, CashAuditEntry(action: 'Edited transaction $id', userName: editedBy, timestamp: DateTime.now())],
    );
    return true;
  }

  /// FR-CASH-006 – Delete Transaction
  Future<bool> deleteTransaction(String id, {required String deletedBy}) async {
    final target = state.transactions.firstWhere((t) => t.id == id);
    if (target.isLocked) return false;

    final newList = state.transactions.where((t) => t.id != id).toList();
    state = state.copyWith(
      transactions: _recalculateAll(newList),
      auditLog: [...state.auditLog, CashAuditEntry(action: 'Deleted transaction $id', userName: deletedBy, timestamp: DateTime.now())],
    );
    return true;
  }

  /// Full recalculation across the entire Cash Book (there's only one
  /// running balance here, unlike Khata which has one per party).
  List<CashTransaction> _recalculateAll(List<CashTransaction> all) {
    final sorted = [...all]..sort((a, b) => a.date.compareTo(b.date));
    double running = state.openingBalance;
    final rebuilt = <CashTransaction>[];
    for (final t in sorted) {
      final opening = running;
      final closing = t.type.isInflow ? opening + t.amount : opening - t.amount;
      running = closing;
      rebuilt.add(t.copyWith(openingBalance: opening, closingBalance: closing));
    }
    return rebuilt;
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void setFilters(CashFilters filters) => state = state.copyWith(filters: filters);
  void clearFilters() => state = state.copyWith(filters: const CashFilters());

  /// FR-CASH-023 – set limits (Owner/Manager)
  void setCashLimits({double? max, double? min}) {
    state = state.copyWith(maxCashLimit: max, minCashThreshold: min);
  }

  /// FR-CASH-010 – Cash Reconciliation
  Future<double> reconcile({required double physicalCount, String? reason, required String userName}) async {
    final expected = state.currentBalance;
    final difference = physicalCount - expected;

    if (difference != 0) {
      await recordTransaction(
        type: CashTransactionType.adjustment,
        category: 'Reconciliation Adjustment',
        amount: difference.abs(),
        date: DateTime.now(),
        description: difference > 0 ? 'Extra cash found during reconciliation' : 'Missing cash found during reconciliation',
        reason: reason,
        createdBy: userName,
      );
    }
    state = state.copyWith(
      auditLog: [...state.auditLog, CashAuditEntry(action: 'Reconciliation performed (variance: Rs. $difference)', userName: userName, timestamp: DateTime.now())],
    );
    return difference;
  }

  /// FR-CASH-024 – Daily Closing. Locks every transaction dated today.
  Future<void> performDailyClosing({required String closedBy}) async {
    final now = DateTime.now();
    final today = state.todayTransactions;
    final closing = DailyClosing(
      date: now,
      openingBalance: today.isEmpty ? state.currentBalance : today.reduce((a, b) => a.date.isBefore(b.date) ? a : b).openingBalance,
      totalIncome: state.todayIncome,
      totalExpenses: state.todayExpense,
      closingBalance: state.currentBalance,
      closedBy: closedBy,
      closedAt: now,
    );

    final lockedList = [
      for (final t in state.transactions)
        if (t.date.year == now.year && t.date.month == now.month && t.date.day == now.day)
          CashTransaction(
            id: t.id, type: t.type, category: t.category, amount: t.amount, date: t.date,
            description: t.description, partyName: t.partyName, notes: t.notes, reason: t.reason,
            attachmentName: t.attachmentName, openingBalance: t.openingBalance, closingBalance: t.closingBalance,
            createdBy: t.createdBy, createdAt: t.createdAt, editHistory: t.editHistory,
            isSynced: t.isSynced, isLocked: true,
          )
        else
          t,
    ];

    state = state.copyWith(
      transactions: lockedList,
      closings: [...state.closings, closing],
      auditLog: [...state.auditLog, CashAuditEntry(action: 'Daily closing performed', userName: closedBy, timestamp: now)],
    );
  }
}

final cashProvider = StateNotifierProvider<CashNotifier, CashState>((ref) {
  return CashNotifier();
});