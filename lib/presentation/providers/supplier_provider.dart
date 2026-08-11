import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/supplier/supplier_model.dart';
import '../../../../feature/ledger/ledger_models.dart';

/// FR-SUP-007 – Filter Suppliers
enum SupplierFilter { all, active, inactive, outstanding, recent }

class SupplierState {
  final List<Supplier> suppliers;
  final bool isLoading;
  final String searchQuery; // FR-SUP-006
  final SupplierFilter filter; // FR-SUP-007

  const SupplierState({
    this.suppliers = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filter = SupplierFilter.all,
  });

  SupplierState copyWith({
    List<Supplier>? suppliers,
    bool? isLoading,
    String? searchQuery,
    SupplierFilter? filter,
  }) {
    return SupplierState(
      suppliers: suppliers ?? this.suppliers,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
    );
  }

  List<Supplier> get visibleSuppliers {
    var list = suppliers.where((s) {
      if (searchQuery.isEmpty) return true;
      final q = searchQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          (s.companyName?.toLowerCase().contains(q) ?? false) ||
          s.mobile.contains(q) ||
          s.id.toLowerCase().contains(q);
    }).toList();

    switch (filter) {
      case SupplierFilter.active:
        list = list.where((s) => s.status == SupplierStatus.active).toList();
        break;
      case SupplierFilter.inactive:
        list = list.where((s) => s.status == SupplierStatus.inactive).toList();
        break;
      case SupplierFilter.outstanding:
        list = list.where((s) => s.outstandingBalance > 0).toList();
        break;
      case SupplierFilter.recent:
        list = [...list]..sort((a, b) => b.createdDate.compareTo(a.createdDate));
        break;
      case SupplierFilter.all:
        break;
    }
    return list;
  }
}

/// Frontend-only Supplier repository/notifier — mirrors CustomerNotifier
/// structurally, since Customer and Supplier are both "party ledger"
/// entities in the SRS (2.4 and 2.5 share almost the same requirement
/// shape). Swap mock data / mutations for Supabase calls later.
class SupplierNotifier extends StateNotifier<SupplierState> {
  SupplierNotifier() : super(const SupplierState()) {
    // Disable mock supplier data; real data should be loaded from backend repository.
    state = state.copyWith(isLoading: false);
  }

  int _nextId = 205;

  Future<void> _loadMockSuppliers() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();
    state = state.copyWith(
      isLoading: false,
      suppliers: [
        Supplier(
          id: 'SUPP-201',
          name: 'Noor Suppliers',
          companyName: 'Noor Textile Mills',
          mobile: '+923011122334',
          email: 'sales@noortextile.com',
          address: 'Industrial Area, Phase 2',
          city: 'Faisalabad',
          category: 'Raw Material',
          openingBalance: 0,
          status: SupplierStatus.active,
          outstandingBalance: 8200,
          totalPurchases: 890000,
          totalPayments: 881800,
          lastPurchaseDate: now.subtract(const Duration(hours: 1)),
          createdDate: now.subtract(const Duration(days: 250)),
          ledger: [
            LedgerEntry(id: 'S1', date: now.subtract(const Duration(hours: 1)), description: 'Purchase Order #PO-330', type: LedgerEntryType.debit, amount: 8200, runningBalance: 8200),
          ],
          activity: [ActivityLogEntry('Supplier created', now.subtract(const Duration(days: 250)))],
        ),
        Supplier(
          id: 'SUPP-202',
          name: 'Zafar Hardware',
          mobile: '+923455567788',
          address: 'Hall Road',
          city: 'Lahore',
          category: 'Hardware & Fittings',
          openingBalance: 0,
          status: SupplierStatus.active,
          outstandingBalance: 0,
          totalPurchases: 145000,
          totalPayments: 145000,
          lastPurchaseDate: now.subtract(const Duration(days: 4)),
          createdDate: now.subtract(const Duration(days: 120)),
        ),
        Supplier(
          id: 'SUPP-203',
          name: 'Karachi Logistics Co.',
          companyName: 'KLC Freight Services',
          mobile: '+923221231234',
          address: 'Port Qasim Road',
          city: 'Karachi',
          category: 'Transport & Logistics',
          openingBalance: 0,
          status: SupplierStatus.inactive,
          outstandingBalance: 0,
          totalPurchases: 32000,
          totalPayments: 32000,
          createdDate: now.subtract(const Duration(days: 400)),
        ),
      ],
    );
  }

  void setSearchQuery(String query) => state = state.copyWith(searchQuery: query);
  void setFilter(SupplierFilter filter) => state = state.copyWith(filter: filter);

  /// FR-SUP-001 – Add Supplier
  Future<void> addSupplier(Supplier draft) async {
    final id = 'SUPP-${_nextId++}';
    final newSupplier = Supplier(
      id: id,
      name: draft.name,
      companyName: draft.companyName,
      mobile: draft.mobile,
      whatsapp: draft.whatsapp,
      email: draft.email,
      address: draft.address,
      city: draft.city,
      category: draft.category,
      openingBalance: draft.openingBalance,
      notes: draft.notes,
      status: SupplierStatus.active,
      outstandingBalance: draft.openingBalance,
      totalPurchases: 0,
      totalPayments: 0,
      createdDate: DateTime.now(),
      activity: [ActivityLogEntry('Supplier created', DateTime.now())],
    );
    state = state.copyWith(suppliers: [...state.suppliers, newSupplier]);
  }

  /// FR-SUP-002 – Edit Supplier
  Future<void> updateSupplier(Supplier updated) async {
    state = state.copyWith(
      suppliers: [for (final s in state.suppliers) if (s.id == updated.id) updated else s],
    );
  }

  /// FR-SUP-003 – Archive Supplier (prevent hard-delete if history exists)
  Future<void> archiveSupplier(String id) async {
    state = state.copyWith(
      suppliers: [
        for (final s in state.suppliers)
          if (s.id == id) s.copyWith(status: SupplierStatus.inactive) else s,
      ],
    );
  }

  /// FR-SUP-009 – Record Supplier Payment (money going OUT, so it's a
  /// debit-reducing / credit entry against the payable balance — the
  /// entry type recorded here is "credit" from the supplier's ledger
  /// perspective, same convention as customer payments).
  Future<void> recordPayment({
    required String supplierId,
    required double amount,
    required String method,
    String? notes,
  }) async {
    state = state.copyWith(
      suppliers: [
        for (final s in state.suppliers)
          if (s.id == supplierId) _applyPayment(s, amount, method) else s,
      ],
    );
  }

  Supplier _applyPayment(Supplier s, double amount, String method) {
    final newBalance = s.outstandingBalance - amount;
    final entry = LedgerEntry(
      id: 'S${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      description: 'Payment Made ($method)',
      type: LedgerEntryType.credit,
      amount: amount,
      runningBalance: newBalance,
    );
    return Supplier(
      id: s.id, name: s.name, companyName: s.companyName, mobile: s.mobile,
      whatsapp: s.whatsapp, email: s.email, address: s.address, city: s.city,
      category: s.category, openingBalance: s.openingBalance, notes: s.notes,
      status: s.status, outstandingBalance: newBalance,
      totalPurchases: s.totalPurchases,
      totalPayments: s.totalPayments + amount,
      lastPurchaseDate: s.lastPurchaseDate,
      createdDate: s.createdDate,
      ledger: [...s.ledger, entry],
      activity: [...s.activity, ActivityLogEntry('Payment of Rs. $amount made', DateTime.now())],
    );
  }
}

final supplierProvider = StateNotifierProvider<SupplierNotifier, SupplierState>((ref) {
  return SupplierNotifier();
});