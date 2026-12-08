import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../data/models/khata_transaction.dart';
import 'statement_calculator.dart';

class ReportExporter {
  static String formatPdfRs(int paise) {
    final isNeg = paise < 0;
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final rem = abs % 100;
    final formattedRupees = NumberFormat('#,##,##0', 'en_IN').format(rupees);
    final sign = isNeg ? '-' : '';
    if (rem == 0) return '${sign}Rs. $formattedRupees';
    return '${sign}Rs. $formattedRupees.${rem.toString().padLeft(2, '0')}';
  }

  static String sanitizeCsvCell(String cell) {
    final trimmed = cell.trimLeft();
    final safe = (trimmed.startsWith('=') ||
            trimmed.startsWith('+') ||
            trimmed.startsWith('-') ||
            trimmed.startsWith('@'))
        ? "'$cell"
        : cell;
    if (safe.contains(',') || safe.contains('"') || safe.contains('\n')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  static String buildCsv({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    final sb = StringBuffer();
    sb.writeln(headers.map(sanitizeCsvCell).join(','));
    for (final row in rows) {
      sb.writeln(row.map(sanitizeCsvCell).join(','));
    }
    return sb.toString();
  }

  static String buildStatementCsv({
    required AccountStatement statement,
    required String businessName,
  }) {
    final rows = <List<String>>[
      [
        DateFormat('yyyy-MM-dd').format(statement.range.start),
        'Opening Balance',
        '',
        '',
        '',
        (statement.openingBalancePaise / 100).toStringAsFixed(2),
      ],
      ...statement.entries.map((e) {
        final t = e.transaction;
        final isUdhar = t.type == TransactionType.udhar;
        return [
          DateFormat('yyyy-MM-dd').format(t.timestamp),
          t.entrySource,
          t.invoiceNumber ?? '',
          isUdhar ? (t.amountPaise / 100).toStringAsFixed(2) : '',
          !isUdhar ? (t.amountPaise / 100).toStringAsFixed(2) : '',
          (e.runningBalancePaise / 100).toStringAsFixed(2),
        ];
      }),
      [
        DateFormat('yyyy-MM-dd').format(statement.range.end),
        'Closing Balance',
        '',
        (statement.totalUdharPaise / 100).toStringAsFixed(2),
        (statement.totalJamaPaise / 100).toStringAsFixed(2),
        (statement.closingBalancePaise / 100).toStringAsFixed(2),
      ],
    ];

    return buildCsv(
      headers: [
        'Date',
        'Type',
        'Invoice #',
        'Udhar (Dr)',
        'Jama (Cr)',
        'Running Balance',
      ],
      rows: rows,
    );
  }

  static Future<Uint8List> buildStatementPdf({
    required AccountStatement statement,
    required String businessName,
    String? businessPhone,
    String? businessAddress,
    String? logoPath,
  }) async {
    final party = statement.party;
    final rows = statement.entries.map((e) {
      final t = e.transaction;
      final isUdhar = t.type == TransactionType.udhar;
      return [
        DateFormat('dd/MM/yyyy').format(t.timestamp),
        t.invoiceNumber ?? t.entrySource,
        t.note ?? '',
        isUdhar ? formatPdfRs(t.amountPaise) : '-',
        !isUdhar ? formatPdfRs(t.amountPaise) : '-',
        formatPdfRs(e.runningBalancePaise),
      ];
    }).toList();

    return buildPdfReport(
      businessName: businessName,
      reportTitle:
          'Account Statement: ${party.name} (${party.phone}) | Opening: ${formatPdfRs(statement.openingBalancePaise)}',
      range: statement.range,
      headers: ['Date', 'Ref', 'Notes', 'Udhar', 'Jama', 'Balance'],
      rows: rows,
      totalsRow: [
        'Closing',
        '',
        '',
        formatPdfRs(statement.totalUdharPaise),
        formatPdfRs(statement.totalJamaPaise),
        formatPdfRs(statement.closingBalancePaise),
      ],
    );
  }

  static Future<File> saveTextFile({
    required String content,
    required String fileName,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$fileName');
    return file.writeAsString(content, flush: true);
  }

  static Future<Uint8List> buildPdfReport({
    required String businessName,
    required String reportTitle,
    required DateTimeRange range,
    required List<String> headers,
    required List<List<String>> rows,
    List<String>? totalsRow,
  }) async {
    final doc = pw.Document();
    final rangeStr =
        '${DateFormat('dd/MM/yyyy').format(range.start)} - ${DateFormat('dd/MM/yyyy').format(range.end)}';
    final genStr = DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        header: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              businessName,
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              reportTitle,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Period: $rangeStr  |  Generated: $genStr',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 10),
          ],
        ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Powered by BizKhata',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (_) => [
          pw.TableHelper.fromTextArray(
            headerCount: 1,
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headers: headers,
            data: [
              ...rows,
              if (totalsRow != null) totalsRow,
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }
}
