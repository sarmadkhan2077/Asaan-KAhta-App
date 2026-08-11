/// FR-EXP-005 / FR-EXP-024 – Expense statuses. Only Approved/Paid
/// expenses affect financial accounts (Business Rule 3 & 4).
enum ExpenseStatus { draft, pendingApproval, approved, rejected, paid, cancelled }

extension ExpenseStatusX on ExpenseStatus {
  String get label => switch (this) {
    ExpenseStatus.draft => 'Draft',
    ExpenseStatus.pendingApproval => 'Pending Approval',
    ExpenseStatus.approved => 'Approved',
    ExpenseStatus.rejected => 'Rejected',
    ExpenseStatus.paid => 'Paid',
    ExpenseStatus.cancelled => 'Cancelled',
  };

  bool get affectsFinancials => this == ExpenseStatus.approved || this == ExpenseStatus.paid;
}

enum ExpensePaymentMethod { cash, bank, card, mobileWallet, cheque }

extension ExpensePaymentMethodX on ExpensePaymentMethod {
  String get label => switch (this) {
    ExpensePaymentMethod.cash => 'Cash',
    ExpensePaymentMethod.bank => 'Bank Transfer',
    ExpensePaymentMethod.card => 'Card',
    ExpensePaymentMethod.mobileWallet => 'Mobile Wallet',
    ExpensePaymentMethod.cheque => 'Cheque',
  };
}

enum RecurringFrequency { daily, weekly, monthly, quarterly, yearly }

extension RecurringFrequencyX on RecurringFrequency {
  String get label => switch (this) {
    RecurringFrequency.daily => 'Daily',
    RecurringFrequency.weekly => 'Weekly',
    RecurringFrequency.monthly => 'Monthly',
    RecurringFrequency.quarterly => 'Quarterly',
    RecurringFrequency.yearly => 'Yearly',
  };
}

/// FR-EXP-001 – a business expense.
class Expense {
  final String id; // FR-EXP-001: unique Expense ID
  final String title;
  final String category;
  final double amount;
  final ExpensePaymentMethod paymentMethod;
  final DateTime date;
  final String? vendor;
  final String? notes;
  final String? attachmentName;
  final ExpenseStatus status;
  final bool isRecurring; // FR-EXP-006
  final RecurringFrequency? recurringFrequency;
  final String createdBy;
  final DateTime createdAt;

  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.paymentMethod,
    required this.date,
    this.vendor,
    this.notes,
    this.attachmentName,
    this.status = ExpenseStatus.approved,
    this.isRecurring = false,
    this.recurringFrequency,
    required this.createdBy,
    required this.createdAt,
  });

  Expense copyWith({ExpenseStatus? status}) {
    return Expense(
      id: id, title: title, category: category, amount: amount, paymentMethod: paymentMethod, date: date,
      vendor: vendor, notes: notes, attachmentName: attachmentName, status: status ?? this.status,
      isRecurring: isRecurring, recurringFrequency: recurringFrequency, createdBy: createdBy, createdAt: createdAt,
    );
  }
}

/// FR-EXP-012 – a budget for one expense category.
class ExpenseBudget {
  final String category;
  final double monthlyLimit;
  const ExpenseBudget({required this.category, required this.monthlyLimit});
}

/// FR-EXP-014 – Employee Reimbursement request.
class ReimbursementRequest {
  final String id;
  final String employeeName;
  final String description;
  final double amount;
  final ExpenseStatus status;
  final DateTime submittedAt;

  const ReimbursementRequest({
    required this.id,
    required this.employeeName,
    required this.description,
    required this.amount,
    this.status = ExpenseStatus.pendingApproval,
    required this.submittedAt,
  });

  ReimbursementRequest copyWith({ExpenseStatus? status}) {
    return ReimbursementRequest(id: id, employeeName: employeeName, description: description, amount: amount, status: status ?? this.status, submittedAt: submittedAt);
  }
}

const kDefaultExpenseCategories = [
  'Rent', 'Salary', 'Electricity', 'Water', 'Internet', 'Fuel',
  'Marketing', 'Office Supplies', 'Repairs & Maintenance', 'Insurance', 'Taxes', 'Miscellaneous',
];