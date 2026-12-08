enum StockMovementType {
  opening,
  stockIn,
  stockOut,
  adjustment,
  sale,
  saleReversal,
}

class StockMovement {
  final int? id;
  final int productId;
  final StockMovementType movementType;
  final double previousQty;
  final double quantityDelta;
  final double remainingQty;
  final int? invoiceId;
  final String? invoiceNumber;
  final String? reason;
  final DateTime createdAt;

  StockMovement({
    this.id,
    required this.productId,
    required this.movementType,
    required this.previousQty,
    required this.quantityDelta,
    required this.remainingQty,
    this.invoiceId,
    this.invoiceNumber,
    this.reason,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'product_id': productId,
      'movement_type': movementType.name,
      'previous_qty': previousQty,
      'quantity_delta': quantityDelta,
      'remaining_qty': remainingQty,
      'invoice_id': invoiceId,
      'invoice_number': invoiceNumber,
      'reason': reason,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory StockMovement.fromMap(Map<String, dynamic> map) {
    return StockMovement(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      movementType: StockMovementType.values.firstWhere(
        (e) => e.name == map['movement_type'],
        orElse: () => StockMovementType.adjustment,
      ),
      previousQty: (map['previous_qty'] as num).toDouble(),
      quantityDelta: (map['quantity_delta'] as num).toDouble(),
      remainingQty: (map['remaining_qty'] as num).toDouble(),
      invoiceId: map['invoice_id'] as int?,
      invoiceNumber: map['invoice_number'] as String?,
      reason: map['reason'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
