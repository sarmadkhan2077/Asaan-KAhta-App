/// Shared ledger primitives used by Customer Ledger (FR-CUST-005) and
/// Supplier Ledger (FR-SUP-005) — both are "party ledgers" with the
/// same shape: a running list of credit/debit entries and a balance.
/// Reusing one model avoids maintaining two near-identical classes.
enum LedgerEntryType { credit, debit }

class LedgerEntry {
  final String id;
  final DateTime date;
  final String description; // e.g. "Sale Invoice #1042", "Cash Payment"
  final LedgerEntryType type;
  final double amount;
  final double runningBalance;
  final String? attachmentName;

  const LedgerEntry({
    required this.id,
    required this.date,
    required this.description,
    required this.type,
    required this.amount,
    required this.runningBalance,
    this.attachmentName,
  });
}

/// A single note or activity-timeline item (FR-CUST-012, FR-CUST-015).
class ActivityLogEntry {
  final String label;
  final DateTime date;
  const ActivityLogEntry(this.label, this.date);
}