/// FR-INV-025 – Product statuses. Only Active products are sellable
/// (Business Rule / FR-INV-025: "Inactive, Archived, or Discontinued
/// products shall not be available for new sales unless reactivated").
enum ProductStatus { active, inactive, archived, discontinued }

extension ProductStatusX on ProductStatus {
  String get label => switch (this) {
    ProductStatus.active => 'Active',
    ProductStatus.inactive => 'Inactive',
    ProductStatus.archived => 'Archived',
    ProductStatus.discontinued => 'Discontinued',
  };

  bool get isSellable => this == ProductStatus.active;
}

/// FR-INV-008 – the 6 stock adjustment types.
enum StockAdjustmentType { increase, decrease, damage, loss, expired, correction }

extension StockAdjustmentTypeX on StockAdjustmentType {
  String get label => switch (this) {
    StockAdjustmentType.increase => 'Increase',
    StockAdjustmentType.decrease => 'Decrease',
    StockAdjustmentType.damage => 'Damage',
    StockAdjustmentType.loss => 'Loss',
    StockAdjustmentType.expired => 'Expired',
    StockAdjustmentType.correction => 'Correction',
  };

  /// increase/correction can go either way in real life, but as a
  /// standalone adjustment screen we treat Increase+Correction(+) as
  /// additive and the rest as subtractive, matching the common case.
  bool get isAddition => this == StockAdjustmentType.increase;
}

/// FR-INV-013 – a storage location. Products are assigned to one or
/// more warehouses; stock quantities are tracked per warehouse via
/// [StockMovement.warehouseId] rather than a single global number,
/// so Warehouse Transfer (FR-INV-014) has something real to move.
class Warehouse {
  final String id;
  final String name;
  final String code;
  final String address;
  final String? manager;
  final bool isActive;

  const Warehouse({required this.id, required this.name, required this.code, required this.address, this.manager, this.isActive = true});
}

/// FR-INV-005 / FR-INV-006 – simple named lists. Kept as plain string
/// lists (like kBusinessTypes elsewhere) rather than full entities,
/// since "create/edit/archive a category" in this SRS is really just
/// list management, not a rich object.
class InventoryCategory {
  final String id;
  final String name;
  const InventoryCategory({required this.id, required this.name});
}

class Brand {
  final String id;
  final String name;
  const Brand({required this.id, required this.name});
}

/// FR-INV-010 – one row of stock movement history. Created
/// automatically by every sale, purchase, adjustment, and transfer —
/// this is the audit trail FR-INV-009 promises ("no manual stock
/// calculation required").
class StockMovement {
  final String id;
  final String productId;
  final String productName;
  final String type; // e.g. "Purchase", "Sale", "Adjustment: Damage", "Transfer"
  final int quantityIn;
  final int quantityOut;
  final int balanceAfter;
  final String? referenceNumber;
  final String? warehouseId;
  final String userName;
  final DateTime date;

  const StockMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.type,
    this.quantityIn = 0,
    this.quantityOut = 0,
    required this.balanceAfter,
    this.referenceNumber,
    this.warehouseId,
    required this.userName,
    required this.date,
  });
}

/// FR-INV-001 – a product. Field grouping matches the SRS input list.
class Product {
  final String id; // FR-INV-001: unique Product ID
  final String name;
  final String sku;
  final String? barcode; // FR-INV-007
  final String category;
  final String? brand;
  final String unit; // e.g. "pcs", "kg", "box"
  final double purchasePrice;
  final double sellingPrice;
  final int currentStock;
  final int minStockLevel;
  final String warehouseId;
  final String? imageUrl;
  final String? description;
  final ProductStatus status;
  final DateTime createdDate;

  const Product({
    required this.id,
    required this.name,
    required this.sku,
    this.barcode,
    required this.category,
    this.brand,
    required this.unit,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.currentStock,
    required this.minStockLevel,
    required this.warehouseId,
    this.imageUrl,
    this.description,
    this.status = ProductStatus.active,
    required this.createdDate,
  });

  /// FR-INV-004 – Profit Margin shown on the detail screen
  double get profitMargin => sellingPrice == 0 ? 0 : ((sellingPrice - purchasePrice) / sellingPrice) * 100;
  bool get isLowStock => currentStock > 0 && currentStock <= minStockLevel;
  bool get isOutOfStock => currentStock <= 0;

  Product copyWith({
    String? name,
    String? sku,
    String? barcode,
    String? category,
    String? brand,
    String? unit,
    double? purchasePrice,
    double? sellingPrice,
    int? currentStock,
    int? minStockLevel,
    String? warehouseId,
    String? description,
    ProductStatus? status,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      unit: unit ?? this.unit,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      currentStock: currentStock ?? this.currentStock,
      minStockLevel: minStockLevel ?? this.minStockLevel,
      warehouseId: warehouseId ?? this.warehouseId,
      imageUrl: imageUrl,
      description: description ?? this.description,
      status: status ?? this.status,
      createdDate: createdDate,
    );
  }
}

/// FR-INV-023 – Inventory Audit Log entry
class InventoryAuditEntry {
  final String action;
  final String userName;
  final DateTime timestamp;
  const InventoryAuditEntry({required this.action, required this.userName, required this.timestamp});
}

const kDefaultCategories = ['Grocery', 'Electronics', 'Clothing', 'Cosmetics', 'Medicine', 'Stationery', 'Hardware', 'Food & Beverage', 'Services', 'Other'];
const kDefaultUnits = ['pcs', 'kg', 'g', 'box', 'dozen', 'liter', 'meter', 'pack'];