class SalesReturn {
  final int? id;
  final String clientReturnId;
  final String creditNoteNumber;
  final int invoiceId;
  final String invoiceNumber;
  final int customerId;
  final String customerName;
  final int totalRefundPaise;
  final bool isDamaged; // Damaged items are not restored to sellable stock
  final String? reason;
  final DateTime returnDate;
  final DateTime createdAt;

  SalesReturn({
    this.id,
    required this.clientReturnId,
    required this.creditNoteNumber,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.customerId,
    required this.customerName,
    required this.totalRefundPaise,
    this.isDamaged = false,
    this.reason,
    DateTime? returnDate,
    DateTime? createdAt,
  })  : returnDate = returnDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'client_return_id': clientReturnId,
        'credit_note_number': creditNoteNumber,
        'invoice_id': invoiceId,
        'invoice_number': invoiceNumber,
        'customer_id': customerId,
        'customer_name': customerName,
        'total_refund_paise': totalRefundPaise,
        'is_damaged': isDamaged ? 1 : 0,
        'reason': reason,
        'return_date': returnDate.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory SalesReturn.fromMap(Map<String, dynamic> map) => SalesReturn(
        id: map['id'] as int?,
        clientReturnId: map['client_return_id'] as String,
        creditNoteNumber: map['credit_note_number'] as String,
        invoiceId: map['invoice_id'] as int,
        invoiceNumber: map['invoice_number'] as String,
        customerId: map['customer_id'] as int,
        customerName: map['customer_name'] as String,
        totalRefundPaise: map['total_refund_paise'] as int,
        isDamaged: (map['is_damaged'] as int? ?? 0) == 1,
        reason: map['reason'] as String?,
        returnDate:
            DateTime.fromMillisecondsSinceEpoch(map['return_date'] as int),
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );
}

class PurchaseReturn {
  final int? id;
  final String clientReturnId;
  final String debitNoteNumber;
  final int purchaseId;
  final String purchaseNumber;
  final int supplierId;
  final String supplierName;
  final int totalAmountPaise;
  final String? reason;
  final DateTime returnDate;
  final DateTime createdAt;

  PurchaseReturn({
    this.id,
    required this.clientReturnId,
    required this.debitNoteNumber,
    required this.purchaseId,
    required this.purchaseNumber,
    required this.supplierId,
    required this.supplierName,
    required this.totalAmountPaise,
    this.reason,
    DateTime? returnDate,
    DateTime? createdAt,
  })  : returnDate = returnDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'client_return_id': clientReturnId,
        'debit_note_number': debitNoteNumber,
        'purchase_id': purchaseId,
        'purchase_number': purchaseNumber,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'total_amount_paise': totalAmountPaise,
        'reason': reason,
        'return_date': returnDate.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory PurchaseReturn.fromMap(Map<String, dynamic> map) => PurchaseReturn(
        id: map['id'] as int?,
        clientReturnId: map['client_return_id'] as String,
        debitNoteNumber: map['debit_note_number'] as String,
        purchaseId: map['purchase_id'] as int,
        purchaseNumber: map['purchase_number'] as String,
        supplierId: map['supplier_id'] as int,
        supplierName: map['supplier_name'] as String,
        totalAmountPaise: map['total_amount_paise'] as int,
        reason: map['reason'] as String?,
        returnDate:
            DateTime.fromMillisecondsSinceEpoch(map['return_date'] as int),
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );
}
