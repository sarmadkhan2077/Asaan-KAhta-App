import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/sales/sales_models.dart';
import '../../../presentation/providers/inventory_provider.dart';
import '../../../feature/inventory/inventory_models.dart';
import '../../../presentation/providers/khata_provider.dart';
import '../../../feature/khata/domain/khata_models.dart';
import '../../../presentation/providers/cash_provider.dart';
import '../../../feature/cashbook/cash_models.dart';
import '../../../presentation/providers/bank_provider.dart';

class SalesState {
  final List<SalesInvoice> invoices;
  final bool isLoading;
  final String searchQuery;

  const SalesState({this.invoices = const [], this.isLoading = true, this.searchQuery = ''});

  SalesState copyWith({List<SalesInvoice>? invoices, bool? isLoading, String? searchQuery}) {
    return SalesState(invoices: invoices ?? this.invoices, isLoading: isLoading ?? this.isLoading, searchQuery: searchQuery ?? this.searchQuery);
  }

  List<SalesInvoice> get visibleInvoices {
    var list = [...invoices]..sort((a, b) => b.date.compareTo(a.date));
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((i) => i.id.toLowerCase().contains(q) || i.customerName.toLowerCase().contains(q)).toList();
    }
    return list;
  }

  double get todaySalesTotal {
    final now = DateTime.now();
    return invoices
        .where((i) => i.status == InvoiceStatus.completed && i.date.year == now.year && i.date.month == now.month && i.date.day == now.day)
        .fold(0, (sum, i) => sum + i.grandTotal);
  }
}

/// The Sales engine — and the most heavily cross-module notifier in
/// the app. Unlike CashTransferScreen (where two providers were
/// orchestrated from the SCREEN layer because it was one simple
/// two-sided action), invoice creation has many small steps that must
/// all succeed or the invoice shouldn't be saved at all (stock check
/// per line item, then stock deduction, then ledger entry, then
/// payment-account update). Keeping that sequence inside ONE notifier
/// method — with access to `ref` — means it can't be half-applied by
/// a screen forgetting a step. This is the pattern to point to in
/// viva when asked "how do modules talk to each other."
class SalesNotifier extends StateNotifier<SalesState> {
  final Ref ref;
  SalesNotifier(this.ref) : super(const SalesState()) {
    _init();
  }

  int _nextInvoiceNumber = 1001;

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(isLoading: false);
  }

  String _generateInvoiceId() => 'INV-${DateTime.now().year}-${(_nextInvoiceNumber++).toString().padLeft(6, '0')}'; // FR-SALES-002

  /// FR-SALES-001/005/006/010/011/012/013 – Create Sales Invoice.
  /// Returns null on success, or an error message on failure (e.g.
  /// insufficient stock) so the screen can show it without the
  /// notifier needing to know about SnackBars.
  Future<String?> createInvoice({
    required String? customerId,
    required String customerName,
    required bool isWalkIn,
    required List<SalesInvoiceItem> items,
    required double invoiceDiscount,
    required double taxPercent,
    required SalesPaymentMethod paymentMethod,
    required double paidAmount,
    DateTime? dueDate,
    String? notes,
    required String bankAccountId,
    required String createdBy,
  }) async {
    if (items.isEmpty) return 'Add at least one product to the invoice';

    // FR-SALES-005 + Business Rule 2: stock cannot go negative.
    final inventoryState = ref.read(inventoryProvider);
    for (final item in items) {
      final product = inventoryState.products.firstWhere((p) => p.id == item.productId);
      if (product.currentStock < item.quantity) {
        return 'Insufficient stock for ${product.name} (only ${product.currentStock} ${product.unit} available)';
      }
    }

    final subtotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final taxableAmount = subtotal - invoiceDiscount;
    final taxAmount = taxableAmount * (taxPercent / 100);
    final grandTotal = taxableAmount + taxAmount;
    final remaining = grandTotal - paidAmount;

    final invoice = SalesInvoice(
      id: _generateInvoiceId(), customerId: customerId, customerName: customerName, isWalkIn: isWalkIn,
      date: DateTime.now(), items: items, subtotal: subtotal, invoiceDiscount: invoiceDiscount,
      taxPercent: taxPercent, taxAmount: taxAmount, grandTotal: grandTotal, paymentMethod: paymentMethod,
      paidAmount: paidAmount, remainingBalance: remaining, dueDate: dueDate, notes: notes,
      createdBy: createdBy, createdAt: DateTime.now(),
    );

    // FR-SALES-005 – deduct stock for every line item
    final inventoryNotifier = ref.read(inventoryProvider.notifier);
    for (final item in items) {
      await inventoryNotifier.adjustStock(
        productId: item.productId, type: StockAdjustmentType.decrease, quantity: item.quantity,
        reason: 'Sale ${invoice.id}', userName: createdBy,
      );
    }

    // FR-SALES-011 – Customer Ledger (Khata) integration, only for
    // registered (non-walk-in) customers with an outstanding balance.
    if (!isWalkIn && customerId != null && remaining > 0) {
      await ref.read(khataProvider.notifier).addEntry(
        partyId: customerId, partyName: customerName, partyType: PartyType.customer,
        type: KhataTransactionType.credit, amount: remaining, date: DateTime.now(),
        description: 'Sale Invoice ${invoice.id}', createdBy: createdBy,
      );
    }

    // FR-SALES-012/013 – Cash Book / Bank Book integration for the
    // paid portion (Business Rules 3 & 4).
    if (paidAmount > 0) {
      if (paymentMethod == SalesPaymentMethod.cash) {
        await ref.read(cashProvider.notifier).recordTransaction(
          type: CashTransactionType.income, category: 'Sales', amount: paidAmount, date: DateTime.now(),
          description: 'Sale Invoice ${invoice.id}', partyName: customerName, createdBy: createdBy,
        );
      } else if (paymentMethod != SalesPaymentMethod.credit) {
        await ref.read(bankProvider.notifier).recordDeposit(
          accountId: bankAccountId, category: 'Sales', amount: paidAmount, date: DateTime.now(),
          description: 'Sale Invoice ${invoice.id}', createdBy: createdBy,
        );
      }
    }

    state = state.copyWith(invoices: [...state.invoices, invoice]);
    return null;
  }

  /// FR-SALES-015 – Cancel Invoice: restores inventory and reverses
  /// financial entries (Business Rule 7: cancelled invoices remain in
  /// the system with a cancellation status, they are not deleted).
  Future<void> cancelInvoice(String invoiceId, {required String reason, required String cancelledBy}) async {
    final invoice = state.invoices.firstWhere((i) => i.id == invoiceId);
    if (invoice.status != InvoiceStatus.completed) return;

    final inventoryNotifier = ref.read(inventoryProvider.notifier);
    for (final item in invoice.items) {
      await inventoryNotifier.adjustStock(
        productId: item.productId, type: StockAdjustmentType.increase, quantity: item.quantity,
        reason: 'Cancelled ${invoice.id}', userName: cancelledBy,
      );
    }

    if (!invoice.isWalkIn && invoice.customerId != null && invoice.remainingBalance > 0) {
      await ref.read(khataProvider.notifier).addEntry(
        partyId: invoice.customerId!, partyName: invoice.customerName, partyType: PartyType.customer,
        type: KhataTransactionType.adjustment, amount: invoice.remainingBalance, date: DateTime.now(),
        description: 'Cancellation reversal for ${invoice.id}', reason: reason, createdBy: cancelledBy,
      );
    }

    state = state.copyWith(
      invoices: [for (final i in state.invoices) if (i.id == invoiceId) i.copyWith(status: InvoiceStatus.cancelled, cancelReason: reason) else i],
    );
  }

  /// FR-SALES-014 – Sales Return (simplified: whole-invoice return).
  /// Increases stock, reduces recognized sales, updates customer
  /// ledger, and generates a return reference — same mechanics as
  /// cancellation but modeled as its own status for reporting clarity.
  Future<void> processReturn(String invoiceId, {required String reason, required String processedBy}) async {
    final invoice = state.invoices.firstWhere((i) => i.id == invoiceId);
    if (invoice.status != InvoiceStatus.completed) return;

    final inventoryNotifier = ref.read(inventoryProvider.notifier);
    for (final item in invoice.items) {
      await inventoryNotifier.adjustStock(
        productId: item.productId, type: StockAdjustmentType.increase, quantity: item.quantity,
        reason: 'Return ${invoice.id}', userName: processedBy,
      );
    }
    if (!invoice.isWalkIn && invoice.customerId != null) {
      await ref.read(khataProvider.notifier).addEntry(
        partyId: invoice.customerId!, partyName: invoice.customerName, partyType: PartyType.customer,
        type: KhataTransactionType.returnItem, amount: invoice.grandTotal, date: DateTime.now(),
        description: 'Sales return for ${invoice.id}', reason: reason, createdBy: processedBy,
      );
    }
    state = state.copyWith(
      invoices: [for (final i in state.invoices) if (i.id == invoiceId) i.copyWith(status: InvoiceStatus.returned, cancelReason: reason) else i],
    );
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
}

final salesProvider = StateNotifierProvider<SalesNotifier, SalesState>((ref) {
  return SalesNotifier(ref);
});