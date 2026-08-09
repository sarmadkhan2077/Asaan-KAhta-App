/// FR-SALES-009 – supported payment methods. "Split" is flagged as a
/// stub (see AddSalesInvoiceScreen) since true multi-method splitting
/// needs a richer line-item payment UI than this build implements.
enum SalesPaymentMethod { cash, bank, card, mobileWallet, credit }

extension SalesPaymentMethodX on SalesPaymentMethod {
  String get label => switch (this) {
    SalesPaymentMethod.cash => 'Cash',
    SalesPaymentMethod.bank => 'Bank Transfer',
    SalesPaymentMethod.card => 'Card',
    SalesPaymentMethod.mobileWallet => 'Mobile Wallet',
    SalesPaymentMethod.credit => 'Credit Sale',
  };
}

enum InvoiceStatus { completed, cancelled, returned }

extension InvoiceStatusX on InvoiceStatus {
  String get label => switch (this) {
    InvoiceStatus.completed => 'Completed',
    InvoiceStatus.cancelled => 'Cancelled',
    InvoiceStatus.returned => 'Returned',
  };
}

/// FR-SALES-001 – one product line on an invoice.
class SalesInvoiceItem {
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double discount; // FR-SALES-007 – product-level discount (fixed amount)

  const SalesInvoiceItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.discount = 0,
  });

  double get lineTotal => (unitPrice * quantity) - discount;
}

/// FR-SALES-001/002/006 – a completed sales invoice.
class SalesInvoice {
  final String id; // FR-SALES-002: e.g. INV-2026-000001
  final String? customerId;
  final String customerName; // "Walk-in Customer" if no customerId
  final bool isWalkIn; // FR-SALES-003
  final DateTime date;
  final List<SalesInvoiceItem> items;
  final double subtotal;
  final double invoiceDiscount; // FR-SALES-007 – invoice-level discount
  final double taxPercent; // FR-SALES-008
  final double taxAmount;
  final double grandTotal; // FR-SALES-006
  final SalesPaymentMethod paymentMethod;
  final double paidAmount; // FR-SALES-010
  final double remainingBalance;
  final DateTime? dueDate;
  final InvoiceStatus status;
  final String? cancelReason;
  final String? notes;
  final String createdBy;
  final DateTime createdAt;

  const SalesInvoice({
    required this.id,
    this.customerId,
    required this.customerName,
    required this.isWalkIn,
    required this.date,
    required this.items,
    required this.subtotal,
    required this.invoiceDiscount,
    required this.taxPercent,
    required this.taxAmount,
    required this.grandTotal,
    required this.paymentMethod,
    required this.paidAmount,
    required this.remainingBalance,
    this.dueDate,
    this.status = InvoiceStatus.completed,
    this.cancelReason,
    this.notes,
    required this.createdBy,
    required this.createdAt,
  });

  SalesInvoice copyWith({InvoiceStatus? status, String? cancelReason}) {
    return SalesInvoice(
      id: id, customerId: customerId, customerName: customerName, isWalkIn: isWalkIn, date: date,
      items: items, subtotal: subtotal, invoiceDiscount: invoiceDiscount, taxPercent: taxPercent,
      taxAmount: taxAmount, grandTotal: grandTotal, paymentMethod: paymentMethod, paidAmount: paidAmount,
      remainingBalance: remainingBalance, dueDate: dueDate, status: status ?? this.status,
      cancelReason: cancelReason ?? this.cancelReason, notes: notes, createdBy: createdBy, createdAt: createdAt,
    );
  }
}