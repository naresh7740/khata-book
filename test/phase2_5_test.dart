import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/core/utils/report_calculator.dart';
import 'package:bizkhata/core/utils/report_exporter.dart';
import 'package:bizkhata/data/models/invoice.dart';
import 'package:bizkhata/data/models/invoice_payment.dart';
import 'package:bizkhata/data/models/khata_transaction.dart';

void main() {
  test('Indian Financial Year date range resolves April 1 to March 31', () {
    final decRange = ReportCalculator.resolveDateRange(
      ReportDatePreset.thisFinancialYear,
      now: DateTime(2026, 12, 8),
    );
    expect(decRange.start, DateTime(2026, 4, 1));

    final febRange = ReportCalculator.resolveDateRange(
      ReportDatePreset.lastFinancialYear,
      now: DateTime(2026, 2, 15),
    );
    expect(febRange.start, DateTime(2024, 4, 1));
    expect(febRange.end.year, 2025);
    expect(febRange.end.month, 3);
    expect(febRange.end.day, 31);
  });

  test('Sales report excludes drafts and calculates totals accurately', () {
    final range = DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31, 23, 59, 59),
    );
    final invoices = [
      Invoice(
        clientInvoiceId: 'i1',
        invoiceNumber: 'MGS001',
        customerId: 1,
        customerName: 'A',
        invoiceDate: DateTime(2026, 12, 5),
        status: InvoiceStatus.finalized,
        subtotalPaise: 100000,
        discountPaise: 10000,
        totalPaise: 90000,
        paidPaise: 90000,
      ),
      Invoice(
        clientInvoiceId: 'i2',
        invoiceNumber: 'DRAFT-1',
        customerId: 1,
        customerName: 'A',
        invoiceDate: DateTime(2026, 12, 6),
        status: InvoiceStatus.draft,
        subtotalPaise: 50000,
        totalPaise: 50000,
      ),
    ];

    final summary = ReportCalculator.computeSalesReport(invoices, range);
    expect(summary.invoiceCount, 1);
    expect(summary.netSalesPaise, 90000);
    expect(summary.totalDiscountPaise, 10000);
    expect(summary.paidCount, 1);
  });

  test('Collection report prevents double counting invoice_payment entries', () {
    final range = DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31, 23, 59, 59),
    );
    final payments = [
      InvoicePayment(
        clientPaymentId: 'p1',
        invoiceId: 1,
        customerId: 1,
        amountPaise: 60000,
        paymentMethod: PaymentMethod.upi,
        paymentDate: DateTime(2026, 12, 8),
      ),
    ];
    final txns = [
      // Linked invoice_payment in transactions must NOT be double-counted
      KhataTransaction(
        clientTxnId: 'inv_pay_1',
        partyId: 1,
        type: TransactionType.jama,
        amountPaise: 60000,
        timestamp: DateTime(2026, 12, 8),
        createdAt: DateTime(2026, 12, 8),
        entrySource: 'invoice_payment',
      ),
      // Manual Jama IS counted
      KhataTransaction(
        clientTxnId: 'man_1',
        partyId: 1,
        type: TransactionType.jama,
        amountPaise: 20000,
        timestamp: DateTime(2026, 12, 8),
        createdAt: DateTime(2026, 12, 8),
        entrySource: 'manual',
      ),
    ];

    final col = ReportCalculator.computeCollectionReport(
      invoicePayments: payments,
      transactions: txns,
      range: range,
    );
    expect(col.invoicePaymentsPaise, 60000);
    expect(col.manualPaymentsPaise, 20000);
    expect(col.totalCollectionPaise, 80000);
  });

  test('Gross profit handles missing historical purchase cost safely', () {
    final range = DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31, 23, 59, 59),
    );
    final invoices = [
      Invoice(
        clientInvoiceId: 'i1',
        invoiceNumber: 'MGS001',
        customerId: 1,
        customerName: 'A',
        invoiceDate: DateTime(2026, 12, 8),
        status: InvoiceStatus.finalized,
        subtotalPaise: 100000,
        totalPaise: 100000,
        items: [
          InvoiceItem(
            productId: 1,
            productName: 'Legacy Item',
            unit: 'pcs',
            quantity: 1,
            unitPricePaise: 100000,
            purchasePricePaise: null,
          ),
        ],
      ),
    ];

    final rows = ReportCalculator.computeProductSalesReport(
      allInvoices: invoices,
      products: const [],
      range: range,
    );
    expect(rows.length, 1);
    expect(rows.first.hasCompleteCost, false);
    expect(rows.first.grossProfitPaise, isNull);
  });

  test('CSV and PDF report exporters produce valid output', () async {
    final csv = ReportExporter.buildCsv(
      headers: ['Bill No', 'Total'],
      rows: [
        ['MGS001', '1000.00'],
      ],
    );
    expect(csv.contains('Bill No,Total'), true);
    expect(csv.contains('MGS001,1000.00'), true);

    final pdfBytes = await ReportExporter.buildPdfReport(
      businessName: 'Mahadev General Store',
      reportTitle: 'Sales Report',
      range: DateTimeRange(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 8),
      ),
      headers: ['Bill No', 'Total'],
      rows: [
        ['MGS001', 'Rs. 1,000'],
      ],
    );
    expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
  });
}
