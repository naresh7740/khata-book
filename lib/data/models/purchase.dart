import 'invoice.dart';

enum PurchaseStatus { draft, finalized }

class PurchaseItem {
  final int? id;
  final int? purchaseId;
  final int? productId;
  final String productName;
  final String unit;
  final double quantity;
  final int unitCostPaise;
  final int discountPaise;
  final int taxPaise;

  PurchaseItem({
    this.id,
    this.purchaseId,
    this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitCostPaise,
    this.discountPaise = 0,
    this.taxPaise = 0,
  });

  int get lineGrossPaise => (quantity * unitCostPaise).round();
  int get lineTotalPaise {
    final t = lineGrossPaise - discountPaise + taxPaise;
    return t < 0 ? 0 : t;
  }

  PurchaseItem copyWith({int? id, int? purchaseId}) => PurchaseItem(
        id: id ?? this.id,
        purchaseId: purchaseId ?? this.purchaseId,
        productId: productId,
        productName: productName,
        unit: unit,
        quantity: quantity,
        unitCostPaise: unitCostPaise,
        discountPaise: discountPaise,
        taxPaise: taxPaise,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        if (purchaseId != null) 'purchase_id': purchaseId,
        'product_id': productId,
        'product_name': productName,
        'unit': unit,
        'quantity': quantity,
        'unit_cost_paise': unitCostPaise,
        'discount_paise': discountPaise,
        'tax_paise': taxPaise,
        'line_total_paise': lineTotalPaise,
      };

  factory PurchaseItem.fromMap(Map<String, dynamic> map) => PurchaseItem(
        id: map['id'] as int?,
        purchaseId: map['purchase_id'] as int?,
        productId: map['product_id'] as int?,
        productName: map['product_name'] as String,
        unit: map['unit'] as String,
        quantity: (map['quantity'] as num).toDouble(),
        unitCostPaise: map['unit_cost_paise'] as int,
        discountPaise: (map['discount_paise'] as int?) ?? 0,
        taxPaise: (map['tax_paise'] as int?) ?? 0,
      );
}

class Purchase {
  final int? id;
  final String clientPurchaseId;
  final String purchaseNumber; // Internal sequential ref e.g. PUR001
  final String? supplierInvoiceNumber;
  final int supplierId;
  final String supplierName;
  final DateTime purchaseDate;
  final PurchaseStatus status;
  final int subtotalPaise;
  final int discountPaise;
  final int taxPaise;
  final int extraChargesPaise;
  final int totalPaise;
  final int paidPaise;
  final PaymentMethod paymentMethod;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PurchaseItem> items;

  Purchase({
    this.id,
    required this.clientPurchaseId,
    required this.purchaseNumber,
    this.supplierInvoiceNumber,
    required this.supplierId,
    required this.supplierName,
    required this.purchaseDate,
    this.status = PurchaseStatus.draft,
    required this.subtotalPaise,
    this.discountPaise = 0,
    this.taxPaise = 0,
    this.extraChargesPaise = 0,
    required this.totalPaise,
    this.paidPaise = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.items = const [],
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get balanceDuePaise {
    final d = totalPaise - paidPaise;
    return d < 0 ? 0 : d;
  }

  Purchase copyWith({
    int? id,
    String? purchaseNumber,
    int? paidPaise,
    PurchaseStatus? status,
  }) =>
      Purchase(
        id: id ?? this.id,
        clientPurchaseId: clientPurchaseId,
        purchaseNumber: purchaseNumber ?? this.purchaseNumber,
        supplierInvoiceNumber: supplierInvoiceNumber,
        supplierId: supplierId,
        supplierName: supplierName,
        purchaseDate: purchaseDate,
        status: status ?? this.status,
        subtotalPaise: subtotalPaise,
        discountPaise: discountPaise,
        taxPaise: taxPaise,
        extraChargesPaise: extraChargesPaise,
        totalPaise: totalPaise,
        paidPaise: paidPaise ?? this.paidPaise,
        paymentMethod: paymentMethod,
        notes: notes,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        items: items,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'client_purchase_id': clientPurchaseId,
        'purchase_number': purchaseNumber,
        'supplier_invoice_number': supplierInvoiceNumber,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'purchase_date': purchaseDate.millisecondsSinceEpoch,
        'status': status.name,
        'subtotal_paise': subtotalPaise,
        'discount_paise': discountPaise,
        'tax_paise': taxPaise,
        'extra_charges_paise': extraChargesPaise,
        'total_paise': totalPaise,
        'paid_paise': paidPaise,
        'payment_method': paymentMethod.name,
        'notes': notes,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory Purchase.fromMap(Map<String, dynamic> map,
          {List<PurchaseItem> items = const []}) =>
      Purchase(
        id: map['id'] as int?,
        clientPurchaseId: map['client_purchase_id'] as String,
        purchaseNumber: map['purchase_number'] as String,
        supplierInvoiceNumber: map['supplier_invoice_number'] as String?,
        supplierId: map['supplier_id'] as int,
        supplierName: map['supplier_name'] as String,
        purchaseDate:
            DateTime.fromMillisecondsSinceEpoch(map['purchase_date'] as int),
        status: PurchaseStatus.values.firstWhere(
          (e) => e.name == map['status'],
          orElse: () => PurchaseStatus.draft,
        ),
        subtotalPaise: map['subtotal_paise'] as int,
        discountPaise: (map['discount_paise'] as int?) ?? 0,
        taxPaise: (map['tax_paise'] as int?) ?? 0,
        extraChargesPaise: (map['extra_charges_paise'] as int?) ?? 0,
        totalPaise: map['total_paise'] as int,
        paidPaise: (map['paid_paise'] as int?) ?? 0,
        paymentMethod: PaymentMethod.values.firstWhere(
          (e) => e.name == map['payment_method'],
          orElse: () => PaymentMethod.cash,
        ),
        notes: map['notes'] as String?,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
        items: items,
      );
}
