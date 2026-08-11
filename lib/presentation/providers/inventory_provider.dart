import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../feature/inventory/inventory_models.dart';

/// FR-INV-018 – Product Filters
enum InventoryFilter { all, lowStock, outOfStock, active, archived }

class InventoryState {
  final List<Product> products;
  final List<InventoryCategory> categories;
  final List<Brand> brands;
  final List<Warehouse> warehouses;
  final List<StockMovement> movements;
  final List<InventoryAuditEntry> auditLog;
  final bool isLoading;
  final String searchQuery; // FR-INV-017
  final InventoryFilter filter;
  final String? categoryFilter;
  final String? warehouseFilter;

  const InventoryState({
    this.products = const [],
    this.categories = const [],
    this.brands = const [],
    this.warehouses = const [],
    this.movements = const [],
    this.auditLog = const [],
    this.isLoading = true,
    this.searchQuery = '',
    this.filter = InventoryFilter.all,
    this.categoryFilter,
    this.warehouseFilter,
  });

  InventoryState copyWith({
    List<Product>? products,
    List<InventoryCategory>? categories,
    List<Brand>? brands,
    List<Warehouse>? warehouses,
    List<StockMovement>? movements,
    List<InventoryAuditEntry>? auditLog,
    bool? isLoading,
    String? searchQuery,
    InventoryFilter? filter,
    String? categoryFilter,
    bool clearCategoryFilter = false,
    String? warehouseFilter,
    bool clearWarehouseFilter = false,
  }) {
    return InventoryState(
      products: products ?? this.products,
      categories: categories ?? this.categories,
      brands: brands ?? this.brands,
      warehouses: warehouses ?? this.warehouses,
      movements: movements ?? this.movements,
      auditLog: auditLog ?? this.auditLog,
      isLoading: isLoading ?? this.isLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
      categoryFilter: clearCategoryFilter ? null : (categoryFilter ?? this.categoryFilter),
      warehouseFilter: clearWarehouseFilter ? null : (warehouseFilter ?? this.warehouseFilter),
    );
  }

  /// FR-INV-016 – Inventory Valuation (Average Cost method, as the
  /// SRS specifies FIFO is a "Future Enhancement" — Average Cost is
  /// what we actually implement).
  double get totalValueCost => products.where((p) => p.status != ProductStatus.archived).fold(0, (sum, p) => sum + (p.purchasePrice * p.currentStock));
  double get totalValueSelling => products.where((p) => p.status != ProductStatus.archived).fold(0, (sum, p) => sum + (p.sellingPrice * p.currentStock));
  double get estimatedProfit => totalValueSelling - totalValueCost;
  int get totalStockQuantity => products.where((p) => p.status != ProductStatus.archived).fold(0, (sum, p) => sum + p.currentStock);

  List<Product> get lowStockProducts => products.where((p) => p.isLowStock && p.status == ProductStatus.active).toList();
  List<Product> get outOfStockProducts => products.where((p) => p.isOutOfStock && p.status == ProductStatus.active).toList();

  List<Product> get visibleProducts {
    var list = [...products];

    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((p) =>
      p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          (p.barcode?.contains(q) ?? false) ||
          p.category.toLowerCase().contains(q) ||
          (p.brand?.toLowerCase().contains(q) ?? false)).toList();
    }
    switch (filter) {
      case InventoryFilter.lowStock:
        list = list.where((p) => p.isLowStock).toList();
        break;
      case InventoryFilter.outOfStock:
        list = list.where((p) => p.isOutOfStock).toList();
        break;
      case InventoryFilter.active:
        list = list.where((p) => p.status == ProductStatus.active).toList();
        break;
      case InventoryFilter.archived:
        list = list.where((p) => p.status == ProductStatus.archived).toList();
        break;
      case InventoryFilter.all:
        break;
    }
    if (categoryFilter != null) list = list.where((p) => p.category == categoryFilter).toList();
    if (warehouseFilter != null) list = list.where((p) => p.warehouseId == warehouseFilter).toList();
    return list;
  }
}

/// The Inventory engine. Frontend-only: mock catalog + in-memory stock
/// math. Business Rule 5/6 ("Sales automatically decrease stock...
/// Purchases automatically increase stock") is the seam where the
/// Sales/Purchase modules (not yet built) would call [adjustStock]
/// with type Sale/Purchase — this notifier already exposes that entry
/// point via the generic movement-recording methods below.
class InventoryNotifier extends StateNotifier<InventoryState> {
  InventoryNotifier() : super(const InventoryState()) {
    // Start with empty inventory; real data will be provided by repositories.
    state = state.copyWith(isLoading: false);
  }

  int _nextProductId = 1004;
  int _nextMovementId = 5010;

  Future<void> _loadMockData() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();

    final warehouse1 = const Warehouse(id: 'WH-01', name: 'Main Warehouse', code: 'MAIN', address: 'Industrial Area, Lahore', manager: 'Ali Hassan');
    final warehouse2 = const Warehouse(id: 'WH-02', name: 'Downtown Store', code: 'DT01', address: 'Gulberg III, Lahore');

    final products = [
      Product(id: 'PROD-1001', name: 'Cotton Fabric - White', sku: 'CTN-WHT-001', barcode: '8901234567001', category: 'Clothing', brand: 'Local Mill', unit: 'meter', purchasePrice: 180, sellingPrice: 250, currentStock: 4, minStockLevel: 20, warehouseId: 'WH-01', createdDate: now.subtract(const Duration(days: 200))),
      Product(id: 'PROD-1002', name: 'Zipper 7-inch', sku: 'ZIP-7IN-002', category: 'Hardware', unit: 'pcs', purchasePrice: 8, sellingPrice: 15, currentStock: 12, minStockLevel: 50, warehouseId: 'WH-01', createdDate: now.subtract(const Duration(days: 150))),
      Product(id: 'PROD-1003', name: 'Thread Roll - Black', sku: 'THR-BLK-003', category: 'Hardware', unit: 'pcs', purchasePrice: 25, sellingPrice: 40, currentStock: 0, minStockLevel: 15, warehouseId: 'WH-01', createdDate: now.subtract(const Duration(days: 100))),
      Product(id: 'PROD-1004', name: 'Wireless Mouse', sku: 'ELEC-MOU-004', barcode: '8901234567004', category: 'Electronics', brand: 'Logitech', unit: 'pcs', purchasePrice: 1200, sellingPrice: 1800, currentStock: 34, minStockLevel: 10, warehouseId: 'WH-02', createdDate: now.subtract(const Duration(days: 60))),
    ];

    state = state.copyWith(
      isLoading: false,
      products: products,
      categories: kDefaultCategories.map((c) => InventoryCategory(id: c, name: c)).toList(),
      brands: const [Brand(id: 'B1', name: 'Local Mill'), Brand(id: 'B2', name: 'Logitech')],
      warehouses: [warehouse1, warehouse2],
    );
  }

  /// FR-INV-001 – Add Product
  Future<void> addProduct(Product draft, {required String createdBy}) async {
    final id = 'PROD-${_nextProductId++}';
    final product = draft.copyWith();
    final saved = Product(
      id: id, name: product.name, sku: product.sku, barcode: product.barcode, category: product.category,
      brand: product.brand, unit: product.unit, purchasePrice: product.purchasePrice, sellingPrice: product.sellingPrice,
      currentStock: product.currentStock, minStockLevel: product.minStockLevel, warehouseId: product.warehouseId,
      description: product.description, status: ProductStatus.active, createdDate: DateTime.now(),
    );
    state = state.copyWith(
      products: [...state.products, saved],
      auditLog: [...state.auditLog, InventoryAuditEntry(action: 'Product created: ${saved.name} (${saved.sku})', userName: createdBy, timestamp: DateTime.now())],
    );
    if (saved.currentStock > 0) {
      _recordMovement(product: saved, type: 'Initial Stock', quantityIn: saved.currentStock, userName: createdBy);
    }
  }

  /// FR-INV-002 – Edit Product (stock changes handled separately via
  /// adjustStock, per the SRS: "Stock adjustments shall be recorded
  /// separately")
  Future<void> updateProduct(Product updated, {required String editedBy}) async {
    state = state.copyWith(
      products: [for (final p in state.products) if (p.id == updated.id) updated else p],
      auditLog: [...state.auditLog, InventoryAuditEntry(action: 'Product updated: ${updated.name}', userName: editedBy, timestamp: DateTime.now())],
    );
  }

  /// FR-INV-003 – Archive Product
  Future<void> archiveProduct(String productId, {required String archivedBy}) async {
    state = state.copyWith(
      products: [for (final p in state.products) if (p.id == productId) p.copyWith(status: ProductStatus.archived) else p],
      auditLog: [...state.auditLog, InventoryAuditEntry(action: 'Product archived: $productId', userName: archivedBy, timestamp: DateTime.now())],
    );
  }

  void _recordMovement({required Product product, required String type, int quantityIn = 0, int quantityOut = 0, String? reference, required String userName}) {
    final movement = StockMovement(
      id: 'MOV-${_nextMovementId++}', productId: product.id, productName: product.name, type: type,
      quantityIn: quantityIn, quantityOut: quantityOut, balanceAfter: product.currentStock,
      referenceNumber: reference, warehouseId: product.warehouseId, userName: userName, date: DateTime.now(),
    );
    state = state.copyWith(movements: [...state.movements, movement]);
  }

  /// FR-INV-008 – Stock Adjustment (manual)
  /// FR-INV-009 – also the generic entry point Sales/Purchase modules
  /// would call automatically (Business Rules 5 & 6).
  Future<bool> adjustStock({
    required String productId,
    required StockAdjustmentType type,
    required int quantity,
    required String reason,
    required String userName,
  }) async {
    final product = state.products.firstWhere((p) => p.id == productId);
    final newStock = type.isAddition ? product.currentStock + quantity : product.currentStock - quantity;
    if (newStock < 0) return false; // Exception Handling: Insufficient Stock

    final updated = product.copyWith(currentStock: newStock);
    state = state.copyWith(
      products: [for (final p in state.products) if (p.id == productId) updated else p],
      auditLog: [...state.auditLog, InventoryAuditEntry(action: 'Stock ${type.label} for ${product.name}: $quantity ($reason)', userName: userName, timestamp: DateTime.now())],
    );
    _recordMovement(
      product: updated, type: 'Adjustment: ${type.label}',
      quantityIn: type.isAddition ? quantity : 0, quantityOut: type.isAddition ? 0 : quantity,
      reference: reason, userName: userName,
    );
    return true;
  }

  /// FR-INV-014 – Warehouse Transfer. Business Rule 7: updates stock
  /// in BOTH warehouses. Since [Product.warehouseId] models a product
  /// as living in one warehouse at a time (a simplification vs.
  /// per-warehouse stock rows), a transfer here moves the product
  /// record itself and logs two linked movements.
  Future<bool> transferWarehouse({
    required String productId,
    required String toWarehouseId,
    required int quantity,
    required String userName,
  }) async {
    final product = state.products.firstWhere((p) => p.id == productId);
    if (product.currentStock < quantity) return false;

    final updated = product.copyWith(warehouseId: toWarehouseId);
    state = state.copyWith(
      products: [for (final p in state.products) if (p.id == productId) updated else p],
      auditLog: [...state.auditLog, InventoryAuditEntry(action: 'Transferred $quantity x ${product.name} to $toWarehouseId', userName: userName, timestamp: DateTime.now())],
    );
    _recordMovement(product: product, type: 'Transfer Out', quantityOut: quantity, reference: toWarehouseId, userName: userName);
    _recordMovement(product: updated, type: 'Transfer In', quantityIn: quantity, reference: product.warehouseId, userName: userName);
    return true;
  }

  /// FR-INV-005 – add custom category
  void addCategory(String name) {
    state = state.copyWith(categories: [...state.categories, InventoryCategory(id: name, name: name)]);
  }

  /// FR-INV-006 – add brand
  void addBrand(String name) {
    state = state.copyWith(brands: [...state.brands, Brand(id: name, name: name)]);
  }

  /// FR-INV-013 – add warehouse
  void addWarehouse(Warehouse warehouse) {
    state = state.copyWith(warehouses: [...state.warehouses, warehouse]);
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void setFilter(InventoryFilter filter) => state = state.copyWith(filter: filter);
  void setCategoryFilter(String? category) => category == null ? state = state.copyWith(clearCategoryFilter: true) : state = state.copyWith(categoryFilter: category);
}

final inventoryProvider = StateNotifierProvider<InventoryNotifier, InventoryState>((ref) {
  return InventoryNotifier();
});