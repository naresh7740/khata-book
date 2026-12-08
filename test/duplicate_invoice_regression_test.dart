import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:bizkhata/core/utils/bill_number_helper.dart';
import 'package:bizkhata/data/models/invoice.dart';

void main() {
  test('Uuid v4 generates distinct clientInvoiceIds for identical purchases', () {
    const uuid = Uuid();
    final id1 = uuid.v4();
    final id2 = uuid.v4();
    final id3 = uuid.v4();

    expect(id1, isNot(equals(id2)));
    expect(id2, isNot(equals(id3)));
    expect(id1, isNot(equals(id3)));
  });

  test('Sequence continues to MGS004 after MGS001, MGS002, MGS003', () {
    expect(BillNumberHelper.formatBillNumber('MGS', 1), 'MGS001');
    expect(BillNumberHelper.formatBillNumber('MGS', 2), 'MGS002');
    expect(BillNumberHelper.formatBillNumber('MGS', 3), 'MGS003');
    expect(BillNumberHelper.formatBillNumber('MGS', 4), 'MGS004');
  });

  test('Same customer can have multiple identical invoices with unique IDs', () {
    const uuid = Uuid();
    final inv1 = Invoice(
      clientInvoiceId: uuid.v4(),
      invoiceNumber: 'MGS001',
      customerId: 1,
      customerName: 'mukesh',
      invoiceDate: DateTime(2026, 12, 8),
      status: InvoiceStatus.finalized,
      subtotalPaise: 3600000,
      totalPaise: 3600000,
      paidPaise: 3600000,
      paymentMethod: PaymentMethod.bank,
    );
    final inv2 = Invoice(
      clientInvoiceId: uuid.v4(),
      invoiceNumber: 'MGS002',
      customerId: 1,
      customerName: 'mukesh',
      invoiceDate: DateTime(2026, 12, 8),
      status: InvoiceStatus.finalized,
      subtotalPaise: 3600000,
      totalPaise: 3600000,
      paidPaise: 3600000,
      paymentMethod: PaymentMethod.bank,
    );

    expect(inv1.clientInvoiceId, isNot(equals(inv2.clientInvoiceId)));
    expect(inv1.invoiceNumber, isNot(equals(inv2.invoiceNumber)));
  });
}
