class Product {
  final int? id;
  final String name;
  final String? sku;
  final String category;
  final String unit;
  final int purchasePricePaise;
  final int sellingPricePaise;
  final bool isArchived;
  final double openingStock;
  final double currentStock;
  final double lowStockAlert;
  final bool trackInventory;
  final DateTime createdAt;
  final DateTime updatedAt;

  Product({
    this.id,
    required this.name,
    this.sku,
    required this.category,
    required this.unit,
    required this.purchasePricePaise,
    required this.sellingPricePaise,
    this.isArchived = false,
    this.openingStock = 0.0,
    this.currentStock = 0.0,
    this.lowStockAlert = 0.0,
    this.trackInventory = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Product copyWith({
    int? id,
    String? name,
    String? sku,
    bool clearSku = false,
    String? category,
    String? unit,
    int? purchasePricePaise,
    int? sellingPricePaise,
    bool? isArchived,
    double? openingStock,
    double? currentStock,
    double? lowStockAlert,
    bool? trackInventory,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: clearSku ? null : (sku ?? this.sku),
      category: category ?? this.category,
      unit: unit ?? this.unit,
      purchasePricePaise: purchasePricePaise ?? this.purchasePricePaise,
      sellingPricePaise: sellingPricePaise ?? this.sellingPricePaise,
      isArchived: isArchived ?? this.isArchived,
      openingStock: openingStock ?? this.openingStock,
      currentStock: currentStock ?? this.currentStock,
      lowStockAlert: lowStockAlert ?? this.lowStockAlert,
      trackInventory: trackInventory ?? this.trackInventory,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'sku': sku,
      'category': category,
      'unit': unit,
      'purchase_price_paise': purchasePricePaise,
      'selling_price_paise': sellingPricePaise,
      'is_archived': isArchived ? 1 : 0,
      'opening_stock': openingStock,
      'current_stock': currentStock,
      'low_stock_alert': lowStockAlert,
      'track_inventory': trackInventory ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      sku: map['sku'] as String?,
      category: map['category'] as String,
      unit: map['unit'] as String,
      purchasePricePaise: map['purchase_price_paise'] as int,
      sellingPricePaise: map['selling_price_paise'] as int,
      isArchived: (map['is_archived'] as int? ?? 0) == 1,
      openingStock: (map['opening_stock'] as num?)?.toDouble() ?? 0.0,
      currentStock: (map['current_stock'] as num?)?.toDouble() ?? 0.0,
      lowStockAlert: (map['low_stock_alert'] as num?)?.toDouble() ?? 0.0,
      trackInventory: (map['track_inventory'] as int? ?? 1) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }
}
