enum TransactionType { udhar, jama }

class KhataTransaction {
  final int? id;
  final String clientTxnId; // Idempotency key to prevent duplicate financial transactions
  final int partyId;
  final TransactionType type;
  final int amountPaise; // Always > 0
  final String? note;
  final DateTime timestamp;
  final DateTime createdAt;

  // Optional joined field for global transaction history
  final String? partyName;

  // Phase 2.4: Invoice-to-Khata linking fields
  final int? invoiceId;
  final String? invoiceNumber;
  final String entrySource; // manual, invoice_sale, invoice_payment, payment_reversal, invoice_cancellation
  final String? paymentMethod;

  const KhataTransaction({
    this.id,
    required this.clientTxnId,
    required this.partyId,
    required this.type,
    required this.amountPaise,
    this.note,
    required this.timestamp,
    required this.createdAt,
    this.partyName,
    this.invoiceId,
    this.invoiceNumber,
    this.entrySource = 'manual',
    this.paymentMethod,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'client_txn_id': clientTxnId,
        'party_id': partyId,
        'type': type.name,
        'amount_paise': amountPaise,
        'note': note,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
        'invoice_id': invoiceId,
        'invoice_number': invoiceNumber,
        'entry_source': entrySource,
        'payment_method': paymentMethod,
      };

  factory KhataTransaction.fromMap(Map<String, dynamic> map) {
    return KhataTransaction(
      id: map['id'] as int?,
      clientTxnId: map['client_txn_id'] as String,
      partyId: map['party_id'] as int,
      type: TransactionType.values.firstWhere((e) => e.name == map['type']),
      amountPaise: map['amount_paise'] as int,
      note: map['note'] as String?,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      partyName: map['party_name'] as String?,
      invoiceId: map['invoice_id'] as int?,
      invoiceNumber: map['invoice_number'] as String?,
      entrySource: (map['entry_source'] as String?) ?? 'manual',
      paymentMethod: map['payment_method'] as String?,
    );
  }
}
