import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/expense/expense_models.dart';
import '../../../presentation/providers/cash_provider.dart';
import '../../../feature/cashbook/cash_models.dart';
import '../../../presentation/providers/bank_provider.dart';

class ExpenseState {
  final List<Expense> expenses;
  final List<String> categories; // FR-EXP-002
  final List<ExpenseBudget> budgets; // FR-EXP-012
  final List<ReimbursementRequest> reimbursements; // FR-EXP-014
  final bool isLoading;
  final String searchQuery; // FR-EXP-015

  const ExpenseState({
    this.expenses = const [],
    this.categories = const [],
    this.budgets = const [],
    this.reimbursements = const [],
    this.isLoading = true,
    this.searchQuery = '',
  });

  ExpenseState copyWith({
    List<Expense>? expenses,
    List<String>? categories,
    List<ExpenseBudget>? budgets,
    List<ReimbursementRequest>? reimbursements,
    bool? isLoading,
    String? searchQuery,
  }) {
    return ExpenseState(
      expenses: expenses ?? this.expenses,
      categories: categories ?? this.categories,
      budgets: budgets ?? this.budgets,
      reimbursements: reimbursements ?? this.reimbursements,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  List<Expense> get visibleExpenses {
    var list = [...expenses]..sort((a, b) => b.date.compareTo(a.date));
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((e) => e.title.toLowerCase().contains(q) || e.category.toLowerCase().contains(q) || (e.vendor?.toLowerCase().contains(q) ?? false)).toList();
    }
    return list;
  }

  /// FR-EXP-017 – only financial-affecting expenses count toward totals.
  double get totalThisMonth {
    final now = DateTime.now();
    return expenses.where((e) => e.status.affectsFinancials && e.date.year == now.year && e.date.month == now.month).fold(0, (sum, e) => sum + e.amount);
  }

  Map<String, double> get categoryBreakdown {
    final map = <String, double>{};
    for (final e in expenses.where((e) => e.status.affectsFinancials)) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  /// FR-EXP-012 – Budget vs Actual
  double spentInCategory(String category) {
    final now = DateTime.now();
    return expenses.where((e) => e.category == category && e.status.affectsFinancials && e.date.year == now.year && e.date.month == now.month).fold(0, (sum, e) => sum + e.amount);
  }
}

/// The Expense engine. Mirrors Cash/Bank Book's structure, but adds
/// an approval workflow gate (Business Rule 3/4: only Approved/Paid
/// expenses touch the Cash Book or Bank Book — a Draft or Pending
/// expense is recorded but financially invisible until approved).
class ExpenseNotifier extends StateNotifier<ExpenseState> {
  final Ref ref;
  ExpenseNotifier(this.ref) : super(const ExpenseState()) {
    // Disable mock expense seeding; keep categories/budgets empty until backend is wired.
    state = state.copyWith(isLoading: false);
  }

  int _nextId = 6003;
  int _nextReimbursementId = 1;

  Future<void> _loadMockData() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();
    state = state.copyWith(
      isLoading: false,
      categories: [...kDefaultExpenseCategories],
      budgets: const [ExpenseBudget(category: 'Rent', monthlyLimit: 20000), ExpenseBudget(category: 'Marketing', monthlyLimit: 15000)],
    );
    await recordExpense(title: 'Office Rent - Monthly', category: 'Rent', amount: 15000, paymentMethod: ExpensePaymentMethod.cash, date: now.subtract(const Duration(hours: 5)), createdBy: 'Ahmed Raza');
    await recordExpense(title: 'Delivery Van Fuel', category: 'Fuel', amount: 3500, paymentMethod: ExpensePaymentMethod.cash, date: now.subtract(const Duration(days: 1, hours: 2)), createdBy: 'Ahmed Raza');
  }

  /// FR-EXP-001 – Record Expense (defaults to Approved for immediate
  /// bookkeeping unless the caller explicitly starts an approval flow).
  Future<void> recordExpense({
    required String title,
    required String category,
    required double amount,
    required ExpensePaymentMethod paymentMethod,
    required DateTime date,
    String? vendor,
    String? notes,
    bool requiresApproval = false,
    bool isRecurring = false,
    RecurringFrequency? recurringFrequency,
    required String createdBy,
    String? bankAccountId,
  }) async {
    final id = 'EXP-${_nextId++}';
    final status = requiresApproval ? ExpenseStatus.pendingApproval : ExpenseStatus.approved;
    final expense = Expense(
      id: id, title: title, category: category, amount: amount, paymentMethod: paymentMethod, date: date,
      vendor: vendor, notes: notes, status: status, isRecurring: isRecurring, recurringFrequency: recurringFrequency,
      createdBy: createdBy, createdAt: DateTime.now(),
    );
    state = state.copyWith(expenses: [...state.expenses, expense]);

    if (status.affectsFinancials) {
      await _postToFinancials(expense, bankAccountId: bankAccountId);
    }
  }

  Future<void> _postToFinancials(Expense expense, {String? bankAccountId}) async {
    // FR-EXP-010/011 – Cash Book / Bank Book integration
    if (expense.paymentMethod == ExpensePaymentMethod.cash) {
      await ref.read(cashProvider.notifier).recordTransaction(
        type: CashTransactionType.expense, category: expense.category, amount: expense.amount, date: expense.date,
        description: expense.title, createdBy: expense.createdBy,
      );
    } else if (bankAccountId != null && bankAccountId.isNotEmpty) {
      await ref.read(bankProvider.notifier).sendCashTransfer(accountId: bankAccountId, amount: expense.amount, date: expense.date, createdBy: expense.createdBy);
    }
  }

  /// FR-EXP-005 – Approve a Pending expense (this is when it actually
  /// hits the books, per Business Rule 3).
  Future<void> approveExpense(String expenseId, {String? bankAccountId}) async {
    final expense = state.expenses.firstWhere((e) => e.id == expenseId);
    final updated = expense.copyWith(status: ExpenseStatus.approved);
    state = state.copyWith(expenses: [for (final e in state.expenses) if (e.id == expenseId) updated else e]);
    await _postToFinancials(updated, bankAccountId: bankAccountId);
  }

  Future<void> rejectExpense(String expenseId) async {
    state = state.copyWith(expenses: [for (final e in state.expenses) if (e.id == expenseId) e.copyWith(status: ExpenseStatus.rejected) else e]);
  }

  /// FR-EXP-004 – Delete Expense (financial reversal noted, not
  /// automatically reversed in Cash/Bank Book here — flagged as the
  /// same manual-review seam Sales/Purchase cancellations handle).
  Future<void> deleteExpense(String expenseId) async {
    state = state.copyWith(expenses: state.expenses.where((e) => e.id != expenseId).toList());
  }

  void addCategory(String name) => state = state.copyWith(categories: [...state.categories, name]);
  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);

  /// FR-EXP-012 – set/update a category budget
  void setBudget(String category, double monthlyLimit) {
    final others = state.budgets.where((b) => b.category != category).toList();
    state = state.copyWith(budgets: [...others, ExpenseBudget(category: category, monthlyLimit: monthlyLimit)]);
  }

  /// FR-EXP-014 – Submit reimbursement request
  Future<void> submitReimbursement({required String employeeName, required String description, required double amount}) async {
    final request = ReimbursementRequest(id: 'RB-${_nextReimbursementId++}', employeeName: employeeName, description: description, amount: amount, submittedAt: DateTime.now());
    state = state.copyWith(reimbursements: [...state.reimbursements, request]);
  }

  /// FR-EXP-014 – Approve reimbursement -> becomes a real expense
  Future<void> approveReimbursement(String requestId, {required String approvedBy}) async {
    final request = state.reimbursements.firstWhere((r) => r.id == requestId);
    state = state.copyWith(
      reimbursements: [for (final r in state.reimbursements) if (r.id == requestId) r.copyWith(status: ExpenseStatus.approved) else r],
    );
    await recordExpense(
      title: 'Reimbursement: ${request.employeeName}', category: 'Miscellaneous', amount: request.amount,
      paymentMethod: ExpensePaymentMethod.cash, date: DateTime.now(), vendor: request.employeeName, createdBy: approvedBy,
    );
  }
}

final expenseProvider = StateNotifierProvider<ExpenseNotifier, ExpenseState>((ref) {
  return ExpenseNotifier(ref);
});