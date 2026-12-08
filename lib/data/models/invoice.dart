enum InvoiceStatus { draft, finalized }

enum PaymentStatus { unpaid, partial, paid }

enum PaymentMethod { cash, upi, bank, card, other }

class InvoiceItem {
  final int? id;
  final int? invoiceId;
  final int? productId;
  final String productName; // Snapshot of historical product name
  final String unit; // Snapshot of unit
  final double quantity; // Supports fractional quantities (e.g. 1.5 kg)
  final int unitPricePaise; // Snapshot of selling price in paise
  final int? purchasePricePaise; // Historical purchase cost snapshot (nullable for pre-2.5)
  final int discountPaise; // Line discount in paise (>= 0, <= lineGross)

  InvoiceItem({
    this.id,
    this.invoiceId,
    this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitPricePaise,
    this.purchasePricePaise,
    this.discountPaise = 0,
  });

  int get lineGrossPaise => (quantity * unitPricePaise).round();

  int get lineTotalPaise {
    final total = lineGrossPaise - discountPaise;
    return total < 0 ? 0 : total;
  }

  InvoiceItem copyWith({
    int? id,
    int? invoiceId,
    int? productId,
    String? productName,
    String? unit,
    double? quantity,
    int? unitPricePaise,
    int? purchasePricePaise,
    int? discountPaise,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      unitPricePaise: unitPricePaise ?? this.unitPricePaise,
      purchasePricePaise: purchasePricePaise ?? this.purchasePricePaise,
      discountPaise: discountPaise ?? this.discountPaise,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (invoiceId != null) 'invoice_id': invoiceId,
      'product_id': productId,
      'product_name': productName,
      'unit': unit,
      'quantity': quantity,
      'unit_price_paise': unitPricePaise,
      if (purchasePricePaise != null) 'purchase_price_paise': purchasePricePaise,
      'discount_paise': discountPaise,
      'line_total_paise': lineTotalPaise,
    };
  }

  factory InvoiceItem.fromMap(Map<String, dynamic> map) {
    return InvoiceItem(
      id: map['id'] as int?,
      invoiceId: map['invoice_id'] as int?,
      productId: map['product_id'] as int?,
      productName: map['product_name'] as String,
      unit: map['unit'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unitPricePaise: map['unit_price_paise'] as int,
      purchasePricePaise: map['purchase_price_paise'] as int?,
      discountPaise: (map['discount_paise'] as int?) ?? 0,
    );
  }
}

class Invoice {
  final int? id;
  final String clientInvoiceId; // Idempotency key to prevent duplicate saves
  final String invoiceNumber; // Sequential, e.g., INV-0001
  final int customerId;
  final String customerName; // Snapshot of customer name
  final DateTime invoiceDate;
  final InvoiceStatus status;
  final int subtotalPaise;
  final int discountPaise; // Invoice-level discount in paise
  final int totalPaise;
  final int paidPaise;
  final PaymentMethod paymentMethod;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<InvoiceItem> items;

  Invoice({
    this.id,
    required this.clientInvoiceId,
    required this.invoiceNumber,
    required this.customerId,
    required this.customerName,
    required this.invoiceDate,
    this.status = InvoiceStatus.draft,
    required this.subtotalPaise,
    this.discountPaise = 0,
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
    final due = totalPaise - paidPaise;
    return due < 0 ? 0 : due;
  }

  PaymentStatus get paymentStatus {
    if (paidPaise <= 0) return PaymentStatus.unpaid;
    if (paidPaise >= totalPaise) return PaymentStatus.paid;
    return PaymentStatus.partial;
  }

  Invoice copyWith({
    int? id,
    String? clientInvoiceId,
    String? invoiceNumber,
    int? customerId,
    String? customerName,
    DateTime? invoiceDate,
    InvoiceStatus? status,
    int? subtotalPaise,
    int? discountPaise,
    int? totalPaise,
    int? paidPaise,
    PaymentMethod? paymentMethod,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<InvoiceItem>? items,
  }) {
    return Invoice(
      id: id ?? this.id,
      clientInvoiceId: clientInvoiceId ?? this.clientInvoiceId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      status: status ?? this.status,
      subtotalPaise: subtotalPaise ?? this.subtotalPaise,
      discountPaise: discountPaise ?? this.discountPaise,
      totalPaise: totalPaise ?? this.totalPaise,
      paidPaise: paidPaise ?? this.paidPaise,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'client_invoice_id': clientInvoiceId,
      'invoice_number': invoiceNumber,
      'customer_id': customerId,
      'customer_name': customerName,
      'invoice_date': invoiceDate.millisecondsSinceEpoch,
      'status': status.name,
      'subtotal_paise': subtotalPaise,
      'discount_paise': discountPaise,
      'total_paise': totalPaise,
      'paid_paise': paidPaise,
      'payment_method': paymentMethod.name,
      'notes': notes,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Invoice.fromMap(Map<String, dynamic> map, {List<InvoiceItem> items = const []}) {
    return Invoice(
      id: map['id'] as int?,
      clientInvoiceId: map['client_invoice_id'] as String,
      invoiceNumber: map['invoice_number'] as String,
      customerId: map['customer_id'] as int,
      customerName: map['customer_name'] as String,
      invoiceDate: DateTime.fromMillisecondsSinceEpoch(map['invoice_date'] as int),
      status: InvoiceStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => InvoiceStatus.draft,
      ),
      subtotalPaise: map['subtotal_paise'] as int,
      discountPaise: (map['discount_paise'] as int?) ?? 0,
      totalPaise: map['total_paise'] as int,
      paidPaise: (map['paid_paise'] as int?) ?? 0,
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == map['payment_method'],
        orElse: () => PaymentMethod.cash,
      ),
      notes: map['notes'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      items: items,
    );
  }
}
