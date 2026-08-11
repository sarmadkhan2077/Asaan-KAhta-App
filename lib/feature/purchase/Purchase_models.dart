/// FR-PUR-009 (mirrors FR-SALES-009) – supported payment methods.
enum PurchasePaymentMethod { cash, bank, card, credit }

extension PurchasePaymentMethodX on PurchasePaymentMethod {
  String get label => switch (this) {
    PurchasePaymentMethod.cash => 'Cash',
    PurchasePaymentMethod.bank => 'Bank Transfer',
    PurchasePaymentMethod.card => 'Card',
    PurchasePaymentMethod.credit => 'Credit Purchase',
  };
}

enum PurchaseInvoiceStatus { completed, cancelled, returned }

extension PurchaseInvoiceStatusX on PurchaseInvoiceStatus {
  String get label => switch (this) {
    PurchaseInvoiceStatus.completed => 'Completed',
    PurchaseInvoiceStatus.cancelled => 'Cancelled',
    PurchaseInvoiceStatus.returned => 'Returned',
  };
}

/// FR-PUR-001 – one product line on a purchase invoice.
class PurchaseInvoiceItem {
  final String productId;
  final String productName;
  final int quantity;
  final double unitCost;

  const PurchaseInvoiceItem({required this.productId, required this.productName, required this.quantity, required this.unitCost});

  double get lineTotal => unitCost * quantity;
}

/// FR-PUR-001/002 – a completed purchase (goods received + supplier invoice).
class PurchaseInvoice {
  final String id; // FR-PUR-002: e.g. PUR-2026-000001
  final String supplierId;
  final String supplierName;
  final DateTime date;
  final List<PurchaseInvoiceItem> items;
  final double subtotal;
  final double taxPercent;
  final double taxAmount;
  final double grandTotal;
  final PurchasePaymentMethod paymentMethod;
  final double paidAmount;
  final double remainingBalance;
  final PurchaseInvoiceStatus status;
  final String? cancelReason;
  final String? notes;
  final String createdBy;
  final DateTime createdAt;

  const PurchaseInvoice({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.date,
    required this.items,
    required this.subtotal,
    required this.taxPercent,
    required this.taxAmount,
    required this.grandTotal,
    required this.paymentMethod,
    required this.paidAmount,
    required this.remainingBalance,
    this.status = PurchaseInvoiceStatus.completed,
    this.cancelReason,
    this.notes,
    required this.createdBy,
    required this.createdAt,
  });

  PurchaseInvoice copyWith({PurchaseInvoiceStatus? status, String? cancelReason}) {
    return PurchaseInvoice(
      id: id, supplierId: supplierId, supplierName: supplierName, date: date, items: items, subtotal: subtotal,
      taxPercent: taxPercent, taxAmount: taxAmount, grandTotal: grandTotal, paymentMethod: paymentMethod,
      paidAmount: paidAmount, remainingBalance: remainingBalance, status: status ?? this.status,
      cancelReason: cancelReason ?? this.cancelReason, notes: notes, createdBy: createdBy, createdAt: createdAt,
    );
  }
}