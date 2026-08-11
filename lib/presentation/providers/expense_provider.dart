import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/expense/expense_models.dart';
import '../../feature/expense/data/expense_repository.dart';
import '../../../presentation/providers/cash_provider.dart';
import '../../../feature/cashbook/cash_models.dart';
import '../../../presentation/providers/bank_provider.dart';
import 'business_provider.dart';
import 'auth_provider.dart';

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
  final ExpenseRepository _repo = ExpenseRepository();
  ExpenseNotifier(this.ref) : super(const ExpenseState()) {
    _load();
    ref.listen(businessProvider, (_, __) => _load());
  }

  Future<void> _load() async {
    state = state.copyWith(isLoading: true);
    final businessId = ref.read(businessProvider).currentBusinessId;
    if (businessId == null) {
      state = state.copyWith(isLoading: false, expenses: [], categories: [], budgets: []);
      return;
    }
    try {
      final expenses = await _repo.fetchAll(businessId);
      final budgets = await _repo.fetchBudgets(businessId);
      state = state.copyWith(isLoading: false, expenses: expenses, budgets: budgets, categories: state.categories);
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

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
    String? bankAccountId,
  }) async {
    final businessId = ref.read(businessProvider).currentBusinessId;
    if (businessId == null) return;
    final createdBy = ref.read(authProvider).userName ?? 'system';
    await _repo.recordExpense(
      businessId: businessId,
      title: title,
      category: category,
      amount: amount,
      paymentMethod: paymentMethod,
      date: date,
      vendor: vendor,
      notes: notes,
      requiresApproval: requiresApproval,
      isRecurring: isRecurring,
      recurringFrequency: recurringFrequency,
      createdBy: createdBy,
      bankAccountId: bankAccountId,
    );
    await _load();
  }

  Future<void> _postToFinancials(Expense expense, {String? bankAccountId}) async {
    if (expense.paymentMethod == ExpensePaymentMethod.cash) {
      await ref.read(cashProvider.notifier).recordTransaction(
        type: CashTransactionType.expense, category: expense.category, amount: expense.amount, date: expense.date,
        description: expense.title, createdBy: expense.createdBy,
      );
    } else if (bankAccountId != null && bankAccountId.isNotEmpty) {
      await ref.read(bankProvider.notifier).sendCashTransfer(accountId: bankAccountId, amount: expense.amount, date: expense.date, createdBy: expense.createdBy);
    }
  }

  Future<void> approveExpense(String expenseId, {String? bankAccountId}) async {
    final approvedBy = ref.read(authProvider).userName ?? 'system';
    await _repo.approveExpense(expenseId, bankAccountId: bankAccountId, approvedBy: approvedBy);
    await _load();
  }

  Future<void> rejectExpense(String expenseId) async {
    await _repo.rejectExpense(expenseId);
    await _load();
  }

  Future<void> deleteExpense(String expenseId) async {
    await _repo.deleteExpense(expenseId);
    await _load();
  }

  Future<void> addCategory(String name) async {
    final businessId = ref.read(businessProvider).currentBusinessId;
    if (businessId == null) return;
    await _repo.addCategory(businessId, name);
    await _load();
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);

  Future<void> setBudget(String category, double monthlyLimit) async {
    final businessId = ref.read(businessProvider).currentBusinessId;
    if (businessId == null) return;
    await _repo.setBudget(businessId, category, monthlyLimit);
    await _load();
  }

  Future<void> submitReimbursement({required String employeeName, required String description, required double amount}) async {
    final businessId = ref.read(businessProvider).currentBusinessId;
    final submittedBy = ref.read(authProvider).userName ?? 'system';
    if (businessId == null) return;
    await _repo.submitReimbursement(businessId, employeeName: employeeName, description: description, amount: amount, submittedBy: submittedBy);
    await _load();
  }

  Future<void> approveReimbursement(String requestId, {required String approvedBy}) async {
    await _repo.approveReimbursement(requestId, approvedBy: approvedBy);
    await _load();
  }
}

final expenseProvider = StateNotifierProvider<ExpenseNotifier, ExpenseState>((ref) {
  return ExpenseNotifier(ref);
});