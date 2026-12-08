import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/core/utils/bill_number_helper.dart';
import 'package:bizkhata/core/utils/pdf_invoice_generator.dart';
import 'package:bizkhata/core/utils/sms_helper.dart';
import 'package:bizkhata/data/models/business_profile.dart';
import 'package:bizkhata/data/models/invoice.dart';
import 'package:bizkhata/data/models/party.dart';

void main() {
  test('Automatic business prefix generation and sequence formatting', () {
    expect(
      BillNumberHelper.generatePrefixFromBusinessName('Mahadev General Store'),
      'MGS',
    );
    expect(
      BillNumberHelper.generatePrefixFromBusinessName('Shree Ram Traders'),
      'SRT',
    );
    expect(BillNumberHelper.generatePrefixFromBusinessName('   '), 'INV');

    expect(BillNumberHelper.formatBillNumber('MGS', 1), 'MGS001');
    expect(BillNumberHelper.formatBillNumber('MGS', 2), 'MGS002');
    expect(BillNumberHelper.formatBillNumber('MGS', 3), 'MGS003');
    expect(BillNumberHelper.formatBillNumber('MGS', 999), 'MGS999');
    expect(BillNumberHelper.formatBillNumber('MGS', 1000), 'MGS1000');
    expect(BillNumberHelper.formatBillNumber('MGS', 1001), 'MGS1001');
    expect(BillNumberHelper.formatBillNumber('custom', 5), 'CUSTOM005');
  });

  test('PDF generation works for single-page and multi-page invoices', () async {
    final profile = BusinessProfile(
      businessName: 'Mahadev General Store',
      ownerName: 'Mahesh Patel',
      phone: '9876543210',
      address: 'MG Road, Ahmedabad',
      updatedAt: DateTime(2026, 12, 8),
    );
    final customer = Party(
      id: 1,
      type: PartyType.customer,
      name: 'Ramesh Traders',
      phone: '9898989898',
      createdAt: DateTime(2026, 12, 8),
    );
    final items = List.generate(
      40,
      (i) => InvoiceItem(
        productId: i + 1,
        productName: 'Product Item ${i + 1}',
        unit: 'pcs',
        quantity: 2,
        unitPricePaise: 10000,
        discountPaise: 500,
      ),
    );
    final invoice = Invoice(
      id: 1,
      clientInvoiceId: 'inv_pdf_1',
      invoiceNumber: 'MGS001',
      customerId: 1,
      customerName: 'Ramesh Traders',
      invoiceDate: DateTime(2026, 12, 8),
      status: InvoiceStatus.finalized,
      subtotalPaise: 780000,
      discountPaise: 0,
      totalPaise: 780000,
      paidPaise: 500000,
      paymentMethod: PaymentMethod.upi,
      items: items,
    );

    expect(
      PdfInvoiceGenerator.buildFileName(invoice, profile.businessName),
      'MGS001_Mahadev_General_Store.pdf',
    );

    final bytes = await PdfInvoiceGenerator.generateInvoicePdf(
      invoice: invoice,
      businessProfile: profile,
      customer: customer,
    );
    expect(bytes.isNotEmpty, true);
    // PDF header signature %PDF-
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('SMS message generation and Indian mobile validation', () {
    expect(SmsHelper.normalizeIndianMobile('9876543210'), '+919876543210');
    expect(SmsHelper.normalizeIndianMobile('+91 98765-43210'), '+919876543210');
    expect(SmsHelper.normalizeIndianMobile('919876543210'), '+919876543210');
    expect(SmsHelper.normalizeIndianMobile('12345'), isNull);
    expect(SmsHelper.normalizeIndianMobile(null), isNull);

    final invoice = Invoice(
      id: 1,
      clientInvoiceId: 'inv_sms_1',
      invoiceNumber: 'MGS001',
      customerId: 1,
      customerName: 'Ramesh Traders',
      invoiceDate: DateTime(2026, 12, 8),
      status: InvoiceStatus.finalized,
      subtotalPaise: 140000,
      discountPaise: 0,
      totalPaise: 140000,
      paidPaise: 100000,
      paymentMethod: PaymentMethod.cash,
    );

    final enMsg = SmsHelper.buildSmsMessage(
      invoice: invoice,
      businessName: 'Mahadev General Store',
      languageCode: 'en',
    );
    expect(enMsg.contains('Dear Ramesh Traders,'), true);
    expect(enMsg.contains('Bill No: MGS001'), true);
    expect(enMsg.contains('Total Amount: Rs. 1,400.00'), true);
    expect(enMsg.contains('Balance Due: Rs. 400.00'), true);
    expect(enMsg.contains('Powered by BizKhata'), true);

    final hiMsg = SmsHelper.buildSmsMessage(
      invoice: invoice,
      businessName: 'Mahadev General Store',
      languageCode: 'hi',
    );
    expect(hiMsg.contains('बिल नं: MGS001'), true);

    final guMsg = SmsHelper.buildSmsMessage(
      invoice: invoice,
      businessName: 'Mahadev General Store',
      languageCode: 'gu',
    );
    expect(guMsg.contains('બિલ નં: MGS001'), true);
  });
}
