import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/core/utils/report_exporter.dart';
import 'package:bizkhata/core/utils/sms_helper.dart';
import 'package:bizkhata/core/utils/statement_calculator.dart';
import 'package:bizkhata/data/models/khata_transaction.dart';
import 'package:bizkhata/data/models/party.dart';

void main() {
  test('Statement calculates opening, closing, and running balances accurately', () {
    final party = Party(
      id: 1,
      type: PartyType.customer,
      name: 'Mukesh',
      phone: '9876543210',
      openingBalancePaise: 500000, // Rs. 5,000
      currentBalancePaise: 1000000, // Rs. 10,000
      createdAt: DateTime(2026, 11, 1),
    );

    final txns = [
      // Before period: +2,000 -> opening for period becomes 7,000
      KhataTransaction(
        id: 1,
        clientTxnId: 't1',
        partyId: 1,
        type: TransactionType.udhar,
        amountPaise: 200000,
        timestamp: DateTime(2026, 11, 15),
        createdAt: DateTime(2026, 11, 15),
      ),
      // In period: +18,000 -> running 25,000
      KhataTransaction(
        id: 2,
        clientTxnId: 't2',
        partyId: 1,
        type: TransactionType.udhar,
        amountPaise: 1800000,
        invoiceNumber: 'MGS001',
        entrySource: 'invoice_sale',
        timestamp: DateTime(2026, 12, 5),
        createdAt: DateTime(2026, 12, 5),
      ),
      // In period: -15,000 -> running 10,000
      KhataTransaction(
        id: 3,
        clientTxnId: 't3',
        partyId: 1,
        type: TransactionType.jama,
        amountPaise: 1500000,
        invoiceNumber: 'MGS001',
        entrySource: 'invoice_payment',
        timestamp: DateTime(2026, 12, 6),
        createdAt: DateTime(2026, 12, 6),
      ),
    ];

    final range = DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31, 23, 59, 59),
    );

    final statement = StatementCalculator.computeStatement(
      party: party,
      partyTransactions: txns,
      range: range,
    );

    expect(statement.openingBalancePaise, 700000);
    expect(statement.totalUdharPaise, 1800000);
    expect(statement.totalJamaPaise, 1500000);
    expect(statement.closingBalancePaise, 1000000);

    // Reverse chronological sorting preserves chronological running balances
    final rev = statement.filterEntries(newestFirst: true);
    expect(rev.first.transaction.id, 3);
    expect(rev.first.runningBalancePaise, 1000000);
    expect(rev.last.transaction.id, 2);
    expect(rev.last.runningBalancePaise, 2500000);
  });

  test('Statement supports negative/advance balances without clamping to zero', () {
    final party = Party(
      id: 2,
      type: PartyType.customer,
      name: 'Advance Customer',
      phone: '9876543211',
      openingBalancePaise: 0,
      currentBalancePaise: -25000,
      createdAt: DateTime(2026, 12, 1),
    );
    final txns = [
      KhataTransaction(
        id: 1,
        clientTxnId: 't_adv',
        partyId: 2,
        type: TransactionType.jama,
        amountPaise: 25000,
        timestamp: DateTime(2026, 12, 5),
        createdAt: DateTime(2026, 12, 5),
      ),
    ];

    final statement = StatementCalculator.computeStatement(
      party: party,
      partyTransactions: txns,
      range: DateTimeRange(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
      ),
    );
    expect(statement.closingBalancePaise, -25000);
  });

  test('Statement CSV sanitizes formula injection and PDF generates cleanly', () async {
    expect(ReportExporter.sanitizeCsvCell('=SUM(A1:A2)'), "'=SUM(A1:A2)");
    expect(ReportExporter.sanitizeCsvCell('+1234'), "'+1234");

    final party = Party(
      id: 1,
      type: PartyType.customer,
      name: 'Mukesh',
      phone: '9876543210',
      createdAt: DateTime(2026, 12, 1),
    );
    final statement = StatementCalculator.computeStatement(
      party: party,
      partyTransactions: const [],
      range: DateTimeRange(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 8),
      ),
    );

    final csv = ReportExporter.buildStatementCsv(
      statement: statement,
      businessName: 'Mahadev General Store',
    );
    expect(csv.contains('Opening Balance'), true);
    expect(csv.contains('Closing Balance'), true);

    final pdfBytes = await ReportExporter.buildStatementPdf(
      statement: statement,
      businessName: 'Mahadev General Store',
    );
    expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
  });

  test('Payment reminder SMS builds localized messages', () {
    final en = SmsHelper.buildPaymentReminderMessage(
      customerName: 'Mukesh',
      businessName: 'Mahadev General Store',
      outstandingPaise: 1000000,
      languageCode: 'en',
    );
    expect(en.contains('Dear Mukesh,'), true);
    expect(en.contains('Rs. 10,000.00'), true);

    final hi = SmsHelper.buildPaymentReminderMessage(
      customerName: 'Mukesh',
      businessName: 'Mahadev General Store',
      outstandingPaise: 1000000,
      languageCode: 'hi',
    );
    expect(hi.contains('प्रिय Mukesh,'), true);

    final gu = SmsHelper.buildPaymentReminderMessage(
      customerName: 'Mukesh',
      businessName: 'Mahadev General Store',
      outstandingPaise: 1000000,
      languageCode: 'gu',
    );
    expect(gu.contains('પ્રિય Mukesh,'), true);
  });
}
