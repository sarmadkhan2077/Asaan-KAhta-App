import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/purchase/purchase models.dart';
import '../../../presentation/providers/inventory_provider.dart';
import '../../../feature/inventory/inventory_models.dart';
import '../../../presentation/providers/khata_provider.dart';
import '../../../feature/khata/domain/khata_models.dart';
import '../../../presentation/providers/cash_provider.dart';
import '../../../feature/cashbook/cash_models.dart';
import '../../../presentation/providers/bank_provider.dart';

class PurchaseState {
  final List<PurchaseInvoice> invoices;
  final bool isLoading;
  final String searchQuery;

  const PurchaseState({this.invoices = const [], this.isLoading = true, this.searchQuery = ''});

  PurchaseState copyWith({List<PurchaseInvoice>? invoices, bool? isLoading, String? searchQuery}) {
    return PurchaseState(invoices: invoices ?? this.invoices, isLoading: isLoading ?? this.isLoading, searchQuery: searchQuery ?? this.searchQuery);
  }

  List<PurchaseInvoice> get visibleInvoices {
    var list = [...invoices]..sort((a, b) => b.date.compareTo(a.date));
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((i) => i.id.toLowerCase().contains(q) || i.supplierName.toLowerCase().contains(q)).toList();
    }
    return list;
  }

  double get todayPurchaseTotal {
    final now = DateTime.now();
    return invoices
        .where((i) => i.status == PurchaseInvoiceStatus.completed && i.date.year == now.year && i.date.month == now.month && i.date.day == now.day)
        .fold(0, (sum, i) => sum + i.grandTotal);
  }
}

/// The Purchase engine — the mirror image of SalesNotifier. Where a
/// sale DEDUCTS stock and CREDITS the customer (they now owe us),
/// a purchase ADDS stock and CREDITS the supplier (we now owe them).
/// Same orchestration shape, opposite direction — good to contrast
/// with SalesNotifier in viva to show you understand the accounting,
/// not just copy-pasted the pattern.
class PurchaseNotifier extends StateNotifier<PurchaseState> {
  final Ref ref;
  PurchaseNotifier(this.ref) : super(const PurchaseState()) {
    _init();
  }

  int _nextInvoiceNumber = 501;

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(isLoading: false);
  }

  String _generateInvoiceId() => 'PUR-${DateTime.now().year}-${(_nextInvoiceNumber++).toString().padLeft(6, '0')}';

  /// FR-PUR-001/005/006 – Create Purchase Invoice (goods received).
  Future<String?> createInvoice({
    required String supplierId,
    required String supplierName,
    required List<PurchaseInvoiceItem> items,
    required double taxPercent,
    required PurchasePaymentMethod paymentMethod,
    required double paidAmount,
    String? notes,
    required String bankAccountId,
    required String createdBy,
  }) async {
    if (items.isEmpty) return 'Add at least one product to the purchase';

    final subtotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final taxAmount = subtotal * (taxPercent / 100);
    final grandTotal = subtotal + taxAmount;
    final remaining = grandTotal - paidAmount;

    final invoice = PurchaseInvoice(
      id: _generateInvoiceId(), supplierId: supplierId, supplierName: supplierName, date: DateTime.now(),
      items: items, subtotal: subtotal, taxPercent: taxPercent, taxAmount: taxAmount, grandTotal: grandTotal,
      paymentMethod: paymentMethod, paidAmount: paidAmount, remainingBalance: remaining, notes: notes,
      createdBy: createdBy, createdAt: DateTime.now(),
    );

    // Business Rule (mirrors FR-INV-009): purchases INCREASE stock.
    final inventoryNotifier = ref.read(inventoryProvider.notifier);
    for (final item in items) {
      await inventoryNotifier.adjustStock(
        productId: item.productId, type: StockAdjustmentType.increase, quantity: item.quantity,
        reason: 'Purchase ${invoice.id}', userName: createdBy,
      );
    }

    // Supplier Ledger integration: unpaid portion increases what WE owe THEM.
    if (remaining > 0) {
      await ref.read(khataProvider.notifier).addEntry(
        partyId: supplierId, partyName: supplierName, partyType: PartyType.supplier,
        type: KhataTransactionType.credit, amount: remaining, date: DateTime.now(),
        description: 'Purchase Invoice ${invoice.id}', createdBy: createdBy,
      );
    }

    // Cash Book / Bank Book integration for the paid portion.
    if (paidAmount > 0) {
      if (paymentMethod == PurchasePaymentMethod.cash) {
        await ref.read(cashProvider.notifier).recordTransaction(
          type: CashTransactionType.expense, category: 'Supplier Payment', amount: paidAmount, date: DateTime.now(),
          description: 'Purchase Invoice ${invoice.id}', partyName: supplierName, createdBy: createdBy,
        );
      } else if (paymentMethod != PurchasePaymentMethod.credit) {
        final success = await ref.read(bankProvider.notifier).sendCashTransfer(accountId: bankAccountId, amount: paidAmount, date: DateTime.now(), createdBy: createdBy);
        if (!success) return 'Insufficient bank balance for this payment';
      }
    }

    state = state.copyWith(invoices: [...state.invoices, invoice]);
    return null;
  }

  /// FR-PUR-015 (mirrors FR-SALES-015) – Cancel Purchase Invoice
  Future<void> cancelInvoice(String invoiceId, {required String reason, required String cancelledBy}) async {
    final invoice = state.invoices.firstWhere((i) => i.id == invoiceId);
    if (invoice.status != PurchaseInvoiceStatus.completed) return;

    final inventoryNotifier = ref.read(inventoryProvider.notifier);
    for (final item in invoice.items) {
      await inventoryNotifier.adjustStock(
        productId: item.productId, type: StockAdjustmentType.decrease, quantity: item.quantity,
        reason: 'Cancelled ${invoice.id}', userName: cancelledBy,
      );
    }
    if (invoice.remainingBalance > 0) {
      await ref.read(khataProvider.notifier).addEntry(
        partyId: invoice.supplierId, partyName: invoice.supplierName, partyType: PartyType.supplier,
        type: KhataTransactionType.adjustment, amount: invoice.remainingBalance, date: DateTime.now(),
        description: 'Cancellation reversal for ${invoice.id}', reason: reason, createdBy: cancelledBy,
      );
    }
    state = state.copyWith(
      invoices: [for (final i in state.invoices) if (i.id == invoiceId) i.copyWith(status: PurchaseInvoiceStatus.cancelled, cancelReason: reason) else i],
    );
  }

  /// FR-PUR-014 (mirrors FR-SALES-014) – Purchase Return
  Future<void> processReturn(String invoiceId, {required String reason, required String processedBy}) async {
    final invoice = state.invoices.firstWhere((i) => i.id == invoiceId);
    if (invoice.status != PurchaseInvoiceStatus.completed) return;

    final inventoryNotifier = ref.read(inventoryProvider.notifier);
    for (final item in invoice.items) {
      await inventoryNotifier.adjustStock(
        productId: item.productId, type: StockAdjustmentType.decrease, quantity: item.quantity,
        reason: 'Return ${invoice.id}', userName: processedBy,
      );
    }
    await ref.read(khataProvider.notifier).addEntry(
      partyId: invoice.supplierId, partyName: invoice.supplierName, partyType: PartyType.supplier,
      type: KhataTransactionType.returnItem, amount: invoice.grandTotal, date: DateTime.now(),
      description: 'Purchase return for ${invoice.id}', reason: reason, createdBy: processedBy,
    );
    state = state.copyWith(
      invoices: [for (final i in state.invoices) if (i.id == invoiceId) i.copyWith(status: PurchaseInvoiceStatus.returned, cancelReason: reason) else i],
    );
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
}

final purchaseProvider = StateNotifierProvider<PurchaseNotifier, PurchaseState>((ref) {
  return PurchaseNotifier(ref);
});