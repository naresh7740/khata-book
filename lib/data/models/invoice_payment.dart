import 'invoice.dart';

class InvoicePayment {
  final int? id;
  final String clientPaymentId;
  final int invoiceId;
  final int customerId;
  final int amountPaise;
  final PaymentMethod paymentMethod;
  final DateTime paymentDate;
  final String? notes;
  final DateTime createdAt;

  InvoicePayment({
    this.id,
    required this.clientPaymentId,
    required this.invoiceId,
    required this.customerId,
    required this.amountPaise,
    this.paymentMethod = PaymentMethod.cash,
    DateTime? paymentDate,
    this.notes,
    DateTime? createdAt,
  })  : paymentDate = paymentDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'client_payment_id': clientPaymentId,
      'invoice_id': invoiceId,
      'customer_id': customerId,
      'amount_paise': amountPaise,
      'payment_method': paymentMethod.name,
      'payment_date': paymentDate.millisecondsSinceEpoch,
      'notes': notes,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory InvoicePayment.fromMap(Map<String, dynamic> map) {
    return InvoicePayment(
      id: map['id'] as int?,
      clientPaymentId: map['client_payment_id'] as String,
      invoiceId: map['invoice_id'] as int,
      customerId: map['customer_id'] as int,
      amountPaise: map['amount_paise'] as int,
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == map['payment_method'],
        orElse: () => PaymentMethod.cash,
      ),
      paymentDate:
          DateTime.fromMillisecondsSinceEpoch(map['payment_date'] as int),
      notes: map['notes'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
