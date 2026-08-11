import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/customer/domain/customer_models.dart';
import '../../../../feature/ledger/ledger_models.dart';

/// FR-CUST-007 – Customer Filters
enum CustomerFilter { all, active, inactive, outstanding, fullyPaid, recent, favorites }

class CustomerState {
  final List<Customer> customers;
  final bool isLoading;
  final String searchQuery; // FR-CUST-006
  final CustomerFilter filter; // FR-CUST-007

  const CustomerState({
    this.customers = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filter = CustomerFilter.all,
  });

  CustomerState copyWith({
    List<Customer>? customers,
    bool? isLoading,
    String? searchQuery,
    CustomerFilter? filter,
  }) {
    return CustomerState(
      customers: customers ?? this.customers,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
    );
  }

  /// Applies FR-CUST-006 (search) and FR-CUST-007 (filter) together.
  /// Kept as a getter (not stored state) so it's always in sync — a
  /// classic Riverpod pattern worth mentioning in viva: derive, don't
  /// duplicate.
  List<Customer> get visibleCustomers {
    var list = customers.where((c) {
      if (searchQuery.isEmpty) return true;
      final q = searchQuery.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.mobile.contains(q) ||
          c.id.toLowerCase().contains(q) ||
          c.address.toLowerCase().contains(q);
    }).toList();

    switch (filter) {
      case CustomerFilter.active:
        list = list.where((c) => c.status == CustomerStatus.active).toList();
        break;
      case CustomerFilter.inactive:
        list = list.where((c) => c.status == CustomerStatus.inactive).toList();
        break;
      case CustomerFilter.outstanding:
        list = list.where((c) => c.currentBalance > 0).toList();
        break;
      case CustomerFilter.fullyPaid:
        list = list.where((c) => c.currentBalance <= 0).toList();
        break;
      case CustomerFilter.recent:
        list = [...list]..sort((a, b) => b.createdDate.compareTo(a.createdDate));
        break;
      case CustomerFilter.favorites:
        list = list.where((c) => c.isFavorite).toList();
        break;
      case CustomerFilter.all:
        break;
    }
    return list;
  }
}

/// Frontend-only Customer repository/notifier. Mock data + local list
/// mutation stand in for Supabase + Hive (per SRS 2.4.1: "synchronize
/// automatically between Hive and Supabase" — FR-CUST-022). Swap the
/// body of each method for a repository call when wiring the backend;
/// the method signatures already match what screens need.
class CustomerNotifier extends StateNotifier<CustomerState> {
  CustomerNotifier() : super(const CustomerState()) {
    // Start with empty real-backed state; replace mock generator with repository calls later.
    state = state.copyWith(isLoading: false);
  }

  int _nextId = 105;

  Future<void> _loadMockCustomers() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();
    state = state.copyWith(
      isLoading: false,
      customers: [
        Customer(
          id: 'CUST-101',
          name: 'Bilal Traders',
          mobile: '+923001234567',
          whatsapp: '+923001234567',
          email: 'bilal@traders.com',
          address: 'Shop 12, Anarkali Bazaar',
          city: 'Lahore',
          customerType: 'Wholesale',
          creditLimit: 50000,
          openingBalance: 0,
          notes: 'Prefers cash on delivery for large orders',
          tags: const ['Wholesale', 'VIP'],
          status: CustomerStatus.active,
          isFavorite: true,
          currentBalance: 12500,
          totalPurchases: 245000,
          totalPayments: 232500,
          lastTransactionDate: now.subtract(const Duration(minutes: 20)),
          createdDate: now.subtract(const Duration(days: 180)),
          ledger: [
            LedgerEntry(id: 'L1', date: now.subtract(const Duration(days: 3)), description: 'Sale Invoice #1042', type: LedgerEntryType.debit, amount: 12500, runningBalance: 12500),
            LedgerEntry(id: 'L2', date: now.subtract(const Duration(days: 10)), description: 'Cash Payment Received', type: LedgerEntryType.credit, amount: 20000, runningBalance: 0),
          ],
          activity: [
            ActivityLogEntry('Customer created', now.subtract(const Duration(days: 180))),
            ActivityLogEntry('Sale Invoice #1042 generated', now.subtract(const Duration(days: 3))),
          ],
        ),
        Customer(
          id: 'CUST-102',
          name: 'Kamran Store',
          mobile: '+923214455667',
          address: 'Main Market',
          city: 'Rawalpindi',
          customerType: 'Retail',
          creditLimit: 10000,
          openingBalance: 0,
          tags: const ['Retail'],
          status: CustomerStatus.active,
          currentBalance: 3400,
          totalPurchases: 34000,
          totalPayments: 30600,
          lastTransactionDate: now.subtract(const Duration(days: 1)),
          createdDate: now.subtract(const Duration(days: 60)),
        ),
        Customer(
          id: 'CUST-103',
          name: 'Sana Fabrics',
          mobile: '+923339988776',
          email: 'sana.fabrics@gmail.com',
          address: 'Liberty Market',
          city: 'Lahore',
          customerType: 'Distributor',
          creditLimit: 100000,
          openingBalance: 5000,
          tags: const ['Distributor', 'VIP'],
          status: CustomerStatus.active,
          currentBalance: 0,
          totalPurchases: 512000,
          totalPayments: 517000,
          lastTransactionDate: now.subtract(const Duration(hours: 3)),
          createdDate: now.subtract(const Duration(days: 400)),
        ),
        Customer(
          id: 'CUST-104',
          name: 'Old Town Grocers',
          mobile: '+923451122334',
          address: 'Old Town',
          city: 'Faisalabad',
          customerType: 'Retail',
          creditLimit: 5000,
          openingBalance: 0,
          status: CustomerStatus.inactive,
          currentBalance: 0,
          totalPurchases: 8000,
          totalPayments: 8000,
          createdDate: now.subtract(const Duration(days: 300)),
        ),
      ],
    );
  }

  void setSearchQuery(String query) => state = state.copyWith(searchQuery: query);
  void setFilter(CustomerFilter filter) => state = state.copyWith(filter: filter);

  /// FR-CUST-001 – Add Customer
  Future<void> addCustomer(Customer draft) async {
    final id = 'CUST-${_nextId++}';
    final newCustomer = Customer(
      id: id,
      name: draft.name,
      mobile: draft.mobile,
      whatsapp: draft.whatsapp,
      email: draft.email,
      address: draft.address,
      city: draft.city,
      customerType: draft.customerType,
      creditLimit: draft.creditLimit,
      openingBalance: draft.openingBalance,
      notes: draft.notes,
      tags: draft.tags,
      status: CustomerStatus.active,
      currentBalance: draft.openingBalance,
      totalPurchases: 0,
      totalPayments: 0,
      createdDate: DateTime.now(),
      activity: [ActivityLogEntry('Customer created', DateTime.now())],
    );
    state = state.copyWith(customers: [...state.customers, newCustomer]);
  }

  /// FR-CUST-002 – Edit Customer
  Future<void> updateCustomer(Customer updated) async {
    state = state.copyWith(
      customers: [
        for (final c in state.customers) if (c.id == updated.id) updated else c,
      ],
    );
  }

  /// FR-CUST-003 – Delete/Archive Customer (Owner/Manager only —
  /// enforced by the screen checking the current user's role before
  /// calling this; the notifier just performs the mutation).
  Future<void> archiveCustomer(String id) async {
    state = state.copyWith(
      customers: [
        for (final c in state.customers)
          if (c.id == id) c.copyWith(status: CustomerStatus.inactive) else c,
      ],
    );
  }

  /// FR-CUST-018 – Customer Favorites
  void toggleFavorite(String id) {
    state = state.copyWith(
      customers: [
        for (final c in state.customers)
          if (c.id == id) c.copyWith(isFavorite: !c.isFavorite) else c,
      ],
    );
  }

  /// FR-CUST-009 – Record Customer Payment.
  /// Updates the customer's ledger + balances. In the real system this
  /// also updates Cash Book and Dashboard (SRS: "automatically update
  /// Customer Ledger, Cash Book, Dashboard") — those cross-module
  /// updates will happen via a shared repository/event once those
  /// modules are wired to real state.
  Future<void> recordPayment({
    required String customerId,
    required double amount,
    required String method,
    String? notes,
  }) async {
    state = state.copyWith(
      customers: [
        for (final c in state.customers)
          if (c.id == customerId) _applyPayment(c, amount, method) else c,
      ],
    );
  }

  Customer _applyPayment(Customer c, double amount, String method) {
    final newBalance = c.currentBalance - amount;
    final entry = LedgerEntry(
      id: 'L${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      description: 'Payment Received ($method)',
      type: LedgerEntryType.credit,
      amount: amount,
      runningBalance: newBalance,
    );
    return Customer(
      id: c.id, name: c.name, mobile: c.mobile, whatsapp: c.whatsapp,
      email: c.email, address: c.address, city: c.city,
      customerType: c.customerType, creditLimit: c.creditLimit,
      openingBalance: c.openingBalance, notes: c.notes, tags: c.tags,
      status: c.status, isFavorite: c.isFavorite,
      currentBalance: newBalance,
      totalPurchases: c.totalPurchases,
      totalPayments: c.totalPayments + amount,
      lastTransactionDate: DateTime.now(),
      createdDate: c.createdDate,
      ledger: [...c.ledger, entry],
      activity: [...c.activity, ActivityLogEntry('Payment of Rs. $amount received', DateTime.now())],
    );
  }
}

final customerProvider = StateNotifierProvider<CustomerNotifier, CustomerState>((ref) {
  return CustomerNotifier();
});