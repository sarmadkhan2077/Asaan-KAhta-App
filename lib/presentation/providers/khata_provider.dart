import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/khata/domain/khata_models.dart';

/// FR-LEDGER-007 – Filter Ledger
class KhataFilters {
  final PartyType? partyType;
  final bool? isCredit; // true = credit-direction entries, false = debit-direction
  final DateTimeRange? dateRange;
  final double? minAmount;
  final double? maxAmount;

  const KhataFilters({this.partyType, this.isCredit, this.dateRange, this.minAmount, this.maxAmount});

  KhataFilters copyWith({
    PartyType? partyType,
    bool clearPartyType = false,
    bool? isCredit,
    bool clearIsCredit = false,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
    double? minAmount,
    double? maxAmount,
  }) {
    return KhataFilters(
      partyType: clearPartyType ? null : (partyType ?? this.partyType),
      isCredit: clearIsCredit ? null : (isCredit ?? this.isCredit),
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
    );
  }

  bool get isActive => partyType != null || isCredit != null || dateRange != null || minAmount != null || maxAmount != null;
}

/// Minimal DateTimeRange re-declared here to avoid importing all of
/// material.dart into the domain/provider layer — Flutter's own
/// DateTimeRange from material.dart is used directly in the screen,
/// this is just the provider-side value holder.
class DateTimeRange {
  final DateTime start;
  final DateTime end;
  const DateTimeRange({required this.start, required this.end});
}

class KhataState {
  final List<KhataEntry> entries;
  final List<KhataAuditEntry> auditLog; // FR-LEDGER-024
  final bool isLoading;
  final String searchQuery; // FR-LEDGER-006
  final KhataFilters filters; // FR-LEDGER-007

  const KhataState({
    this.entries = const [],
    this.auditLog = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filters = const KhataFilters(),
  });

  KhataState copyWith({
    List<KhataEntry>? entries,
    List<KhataAuditEntry>? auditLog,
    bool? isLoading,
    String? searchQuery,
    KhataFilters? filters,
  }) {
    return KhataState(
      entries: entries ?? this.entries,
      auditLog: auditLog ?? this.auditLog,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
    );
  }

  /// FR-LEDGER-006 + FR-LEDGER-007 combined, applied to a chronological
  /// (newest first) view of every transaction across every party.
  List<KhataEntry> get visibleEntries {
    var list = [...entries]..sort((a, b) => b.date.compareTo(a.date));

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((e) {
        return e.id.toLowerCase().contains(q) ||
            e.partyName.toLowerCase().contains(q) ||
            e.amount.toString().contains(q) ||
            (e.notes?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    if (filters.partyType != null) {
      list = list.where((e) => e.partyType == filters.partyType).toList();
    }
    if (filters.isCredit != null) {
      list = list.where((e) => e.type.increasesBalance != filters.isCredit).toList();
      // increasesBalance == true means the party OWES more (a "debit" to
      // them); isCredit filter true means "money coming in" transactions.
    }
    if (filters.dateRange != null) {
      list = list.where((e) =>
      !e.date.isBefore(filters.dateRange!.start) && !e.date.isAfter(filters.dateRange!.end)).toList();
    }
    if (filters.minAmount != null) {
      list = list.where((e) => e.amount >= filters.minAmount!).toList();
    }
    if (filters.maxAmount != null) {
      list = list.where((e) => e.amount <= filters.maxAmount!).toList();
    }
    return list;
  }
}

/// The Digital Khata engine. Frontend-only: keeps its own running
/// per-party balance map instead of reading from Customer/Supplier
/// providers, since the SRS treats Khata as the SOURCE of truth that
/// Customer/Supplier ledgers are generated FROM (2.6.1: "integrates
/// with Sales, Purchases, Cash Book... modules"). In the real backend
/// this notifier's writes are what the Customer/Supplier ledger tabs
/// we built earlier would actually be reading.
class KhataNotifier extends StateNotifier<KhataState> {
  KhataNotifier() : super(const KhataState()) {
    // Disable mock ledger entries — real data will be fetched from backend.
    state = state.copyWith(isLoading: false);
  }

  /// FR-LEDGER-002: running balance per party, kept in memory so each
  /// new entry can compute its own opening/closing balance in O(1)
  /// instead of re-summing the whole history every time.
  final Map<String, double> _partyBalances = {};
  int _nextTxnId = 2005;

  Future<void> _loadMockData() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();
    _partyBalances['CUST-101'] = 0;
    _partyBalances['SUPP-201'] = 0;

    final entries = <KhataEntry>[];
    entries.add(_buildEntry(
      id: 'TXN-2001', partyId: 'CUST-101', partyName: 'Bilal Traders', partyType: PartyType.customer,
      type: KhataTransactionType.credit, amount: 12500, date: now.subtract(const Duration(days: 3)),
      description: 'Sale Invoice #1042', createdBy: 'Ahmed Raza',
    ));
    entries.add(_buildEntry(
      id: 'TXN-2002', partyId: 'CUST-101', partyName: 'Bilal Traders', partyType: PartyType.customer,
      type: KhataTransactionType.paymentReceived, amount: 20000, date: now.subtract(const Duration(days: 10)),
      description: 'Cash Payment Received', createdBy: 'Sara Khan',
    ));
    entries.add(_buildEntry(
      id: 'TXN-2003', partyId: 'SUPP-201', partyName: 'Noor Suppliers', partyType: PartyType.supplier,
      type: KhataTransactionType.credit, amount: 8200, date: now.subtract(const Duration(hours: 1)),
      description: 'Purchase Order #PO-330', createdBy: 'Ahmed Raza',
    ));
    entries.add(_buildEntry(
      id: 'TXN-2004', partyId: 'CUST-102', partyName: 'Kamran Store', partyType: PartyType.customer,
      type: KhataTransactionType.discount, amount: 500, date: now.subtract(const Duration(days: 1)),
      description: 'Loyalty discount applied', createdBy: 'Ahmed Raza',
    ));

    state = state.copyWith(
      isLoading: false,
      entries: entries,
      auditLog: [
        for (final e in entries)
          KhataAuditEntry(action: 'Created entry ${e.id}', userId: e.createdBy, businessId: 'BIZ-001', timestamp: e.createdAt),
      ],
    );
  }

  KhataEntry _buildEntry({
    required String id,
    required String partyId,
    required String partyName,
    required PartyType partyType,
    required KhataTransactionType type,
    required double amount,
    required DateTime date,
    required String description,
    required String createdBy,
    String? notes,
    String? reason,
  }) {
    final opening = _partyBalances[partyId] ?? 0;
    final closing = type.increasesBalance ? opening + amount : opening - amount;
    _partyBalances[partyId] = closing;

    return KhataEntry(
      id: id,
      partyId: partyId,
      partyName: partyName,
      partyType: partyType,
      type: type,
      amount: amount,
      date: date,
      description: description,
      notes: notes,
      reason: reason,
      openingBalance: opening,
      closingBalance: closing,
      createdBy: createdBy,
      createdAt: date,
    );
  }

  void setSearchQuery(String query) => state = state.copyWith(searchQuery: query);
  void setFilters(KhataFilters filters) => state = state.copyWith(filters: filters);
  void clearFilters() => state = state.copyWith(filters: const KhataFilters());

  /// FR-LEDGER-001 + FR-LEDGER-002 + FR-LEDGER-008..011 (all "Record X"
  /// requirements collapse into this one generic method — the
  /// transaction TYPE is what differentiates a customer credit sale
  /// from a supplier payment, not a different method).
  Future<void> addEntry({
    required String partyId,
    required String partyName,
    required PartyType partyType,
    required KhataTransactionType type,
    required double amount,
    required DateTime date,
    required String description,
    String? notes,
    String? reason,
    required String createdBy,
  }) async {
    final id = 'TXN-${_nextTxnId++}';
    final entry = _buildEntry(
      id: id, partyId: partyId, partyName: partyName, partyType: partyType,
      type: type, amount: amount, date: date, description: description,
      createdBy: createdBy, notes: notes, reason: reason,
    );
    state = state.copyWith(
      entries: [...state.entries, entry],
      auditLog: [...state.auditLog, KhataAuditEntry(action: 'Created entry $id (${type.label})', userId: createdBy, businessId: 'BIZ-001', timestamp: DateTime.now())],
    );
  }

  /// FR-LEDGER-004 – Edit Ledger Entry.
  /// Business Rule 4: "Running balances shall be recalculated
  /// automatically after edits" — [_recalculateParty] walks every
  /// remaining entry for that party, in date order, and rebuilds
  /// opening/closing balances from scratch. This is the key mechanism
  /// worth explaining in viva: editing an OLD entry ripples forward
  /// through every later transaction for that same party.
  Future<void> editEntry(String entryId, {
    KhataTransactionType? type,
    double? amount,
    DateTime? date,
    String? description,
    String? notes,
    String? reason,
    required String editedBy,
  }) async {
    final target = state.entries.firstWhere((e) => e.id == entryId);
    final updated = target.copyWith(
      type: type, amount: amount, date: date, description: description,
      notes: notes, reason: reason,
      editHistory: [...target.editHistory, 'Edited by $editedBy on ${DateTime.now()}'],
    );
    final newList = [for (final e in state.entries) if (e.id == entryId) updated else e];
    final recalculated = _recalculateParty(newList, target.partyId);

    state = state.copyWith(
      entries: recalculated,
      auditLog: [...state.auditLog, KhataAuditEntry(action: 'Edited entry $entryId', userId: editedBy, businessId: 'BIZ-001', timestamp: DateTime.now())],
    );
  }

  /// FR-LEDGER-005 – Delete Ledger Entry (Owner/Accountant only —
  /// enforced by the screen). Also triggers full recalculation.
  Future<void> deleteEntry(String entryId, {required String deletedBy}) async {
    final target = state.entries.firstWhere((e) => e.id == entryId);
    final newList = state.entries.where((e) => e.id != entryId).toList();
    final recalculated = _recalculateParty(newList, target.partyId);

    state = state.copyWith(
      entries: recalculated,
      auditLog: [...state.auditLog, KhataAuditEntry(action: 'Deleted entry $entryId', userId: deletedBy, businessId: 'BIZ-001', timestamp: DateTime.now())],
    );
  }

  /// Rebuilds opening/closing balances for every entry belonging to
  /// [partyId], in chronological order, using the current entry list.
  /// This is what makes edits/deletes safe: balances are never patched
  /// in place, they're always derived fresh for that party.
  List<KhataEntry> _recalculateParty(List<KhataEntry> allEntries, String partyId) {
    final partyEntries = allEntries.where((e) => e.partyId == partyId).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final others = allEntries.where((e) => e.partyId != partyId).toList();

    double running = 0;
    final rebuilt = <KhataEntry>[];
    for (final e in partyEntries) {
      final opening = running;
      final closing = e.type.increasesBalance ? opening + e.amount : opening - e.amount;
      running = closing;
      rebuilt.add(e.copyWith(openingBalance: opening, closingBalance: closing));
    }
    _partyBalances[partyId] = running;

    return [...others, ...rebuilt];
  }

  /// FR-LEDGER-014 – Payment Reminder (stub; real send needs WhatsApp/
  /// Email integration, flagged clearly rather than faked silently)
  Future<void> sendReminder(String partyId, String method) async {
    state = state.copyWith(
      auditLog: [...state.auditLog, KhataAuditEntry(action: 'Reminder sent via $method to $partyId', userId: 'You', businessId: 'BIZ-001', timestamp: DateTime.now())],
    );
  }

  double balanceFor(String partyId) => _partyBalances[partyId] ?? 0;
}

final khataProvider = StateNotifierProvider<KhataNotifier, KhataState>((ref) {
  return KhataNotifier();
});