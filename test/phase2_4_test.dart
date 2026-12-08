import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/data/models/invoice.dart';
import 'package:bizkhata/data/models/invoice_payment.dart';
import 'package:bizkhata/data/models/khata_transaction.dart';

void main() {
  test('InvoicePayment serializes and deserializes accurately', () {
    final payment = InvoicePayment(
      id: 1,
      clientPaymentId: 'pay_1',
      invoiceId: 10,
      customerId: 2,
      amountPaise: 600000,
      paymentMethod: PaymentMethod.upi,
      paymentDate: DateTime(2026, 12, 8),
      notes: 'Advance via UPI',
      createdAt: DateTime(2026, 12, 8),
    );

    final map = payment.toMap();
    expect(map['amount_paise'], 600000);
    expect(map['payment_method'], 'upi');

    final restored = InvoicePayment.fromMap(map);
    expect(restored.id, 1);
    expect(restored.invoiceId, 10);
    expect(restored.amountPaise, 600000);
    expect(restored.paymentMethod, PaymentMethod.upi);
    expect(restored.notes, 'Advance via UPI');
  });

  test('KhataTransaction preserves invoice linking metadata', () {
    final txn = KhataTransaction(
      id: 5,
      clientTxnId: 'inv_sale_1',
      partyId: 2,
      type: TransactionType.udhar,
      amountPaise: 1000000,
      note: 'Invoice MGS001',
      timestamp: DateTime(2026, 12, 8),
      createdAt: DateTime(2026, 12, 8),
      invoiceId: 10,
      invoiceNumber: 'MGS001',
      entrySource: 'invoice_sale',
      paymentMethod: 'cash',
    );

    final map = txn.toMap();
    expect(map['invoice_id'], 10);
    expect(map['invoice_number'], 'MGS001');
    expect(map['entry_source'], 'invoice_sale');

    final restored = KhataTransaction.fromMap(map);
    expect(restored.invoiceId, 10);
    expect(restored.invoiceNumber, 'MGS001');
    expect(restored.entrySource, 'invoice_sale');
    expect(restored.paymentMethod, 'cash');
  });

  test('Invoice payment status & balance due for paid, partial, and unpaid', () {
    final partial = Invoice(
      clientInvoiceId: 'inv_1',
      invoiceNumber: 'MGS001',
      customerId: 1,
      customerName: 'Mukesh',
      invoiceDate: DateTime(2026, 12, 8),
      status: InvoiceStatus.finalized,
      subtotalPaise: 1000000,
      totalPaise: 1000000,
      paidPaise: 600000,
    );
    expect(partial.balanceDuePaise, 400000);
    expect(partial.paymentStatus, PaymentStatus.partial);

    final paid = partial.copyWith(paidPaise: 1000000);
    expect(paid.balanceDuePaise, 0);
    expect(paid.paymentStatus, PaymentStatus.paid);

    final unpaid = partial.copyWith(paidPaise: 0);
    expect(unpaid.balanceDuePaise, 1000000);
    expect(unpaid.paymentStatus, PaymentStatus.unpaid);
  });
}
