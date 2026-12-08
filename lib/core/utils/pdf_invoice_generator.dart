import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../data/models/business_profile.dart';
import '../../data/models/invoice.dart';
import '../../data/models/party.dart';

class PdfInvoiceGenerator {
  static String _formatPdfRs(int paise) {
    final isNeg = paise < 0;
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final rem = abs % 100;
    final formattedRupees = NumberFormat('#,##,##0', 'en_IN').format(rupees);
    final sign = isNeg ? '-' : '';
    if (rem == 0) return '${sign}Rs. $formattedRupees';
    return '${sign}Rs. $formattedRupees.${rem.toString().padLeft(2, '0')}';
  }
  static String buildFileName(Invoice invoice, String businessName) {
    final safeBiz = businessName
        .trim()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
    final suffix = safeBiz.isEmpty ? 'BizKhata' : safeBiz;
    return '${invoice.invoiceNumber}_$suffix.pdf';
  }

  static Future<Uint8List> generateInvoicePdf({
    required Invoice invoice,
    BusinessProfile? businessProfile,
    Party? customer,
    String thankYouMessage = 'Thank you! Visit again.',
    String? logoPath,
    bool isReceiptMode = false,
  }) async {
    final doc = pw.Document();
    final bizName = businessProfile?.businessName ?? 'BizKhata';
    final bizPhone = businessProfile?.phone ?? '';
    final bizAddress = businessProfile?.address ?? '';

    pw.MemoryImage? logoImage;
    if (logoPath != null && logoPath.isNotEmpty) {
      final file = File(logoPath);
      if (file.existsSync()) {
        logoImage = pw.MemoryImage(file.readAsBytesSync());
      }
    }

    final dateStr = DateFormat('dd/MM/yyyy hh:mm a').format(invoice.invoiceDate);
    final payStatusLabel = invoice.paymentStatus.name.toUpperCase();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => _buildHeader(
          bizName: bizName,
          bizPhone: bizPhone,
          bizAddress: bizAddress,
          logoImage: logoImage,
          invoiceNumber: invoice.invoiceNumber,
          dateStr: dateStr,
          isReceiptMode: isReceiptMode,
        ),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(color: PdfColors.grey300),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Powered by BizKhata',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ],
        ),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildCustomerBlock(
            customerName: invoice.customerName,
            customerPhone: customer?.phone ?? '',
            customerAddress: customer?.address ?? '',
            paymentMethod: invoice.paymentMethod.name.toUpperCase(),
            paymentStatus: payStatusLabel,
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headerCount: 1,
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blue900,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              1: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
            },
            headers: [
              'Item',
              'Qty',
              'Unit',
              'Rate',
              'Discount',
              'Total',
            ],
            data: invoice.items.map((item) {
              final qtyStr = item.quantity == item.quantity.roundToDouble()
                  ? item.quantity.toInt().toString()
                  : item.quantity.toStringAsFixed(2);
              return [
                item.productName,
                qtyStr,
                item.unit,
                _formatPdfRs(item.unitPricePaise),
                _formatPdfRs(item.discountPaise),
                _formatPdfRs(item.lineTotalPaise),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
                      pw.Text(
                        'Notes:',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        invoice.notes!,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.SizedBox(height: 12),
                    ],
                    pw.Text(
                      thankYouMessage,
                      style: pw.TextStyle(
                        fontStyle: pw.FontStyle.italic,
                        fontSize: 10,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 24),
              pw.Container(
                width: 210,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  children: [
                    _summaryRow('Subtotal',
                        _formatPdfRs(invoice.subtotalPaise)),
                    if (invoice.discountPaise > 0)
                      _summaryRow('Discount',
                          '-${_formatPdfRs(invoice.discountPaise)}'),
                    pw.Divider(color: PdfColors.blue200),
                    _summaryRow(
                      'Grand Total',
                      _formatPdfRs(invoice.totalPaise),
                      bold: true,
                    ),
                    _summaryRow('Received',
                        _formatPdfRs(invoice.paidPaise)),
                    _summaryRow(
                      'Balance Due',
                      _formatPdfRs(invoice.balanceDuePaise),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 36),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Authorized Signature',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<File> savePdfToFile({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$fileName');
    return file.writeAsBytes(bytes, flush: true);
  }

  static pw.Widget _buildHeader({
    required String bizName,
    required String bizPhone,
    required String bizAddress,
    required pw.MemoryImage? logoImage,
    required String invoiceNumber,
    required String dateStr,
    required bool isReceiptMode,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: const pw.BoxDecoration(
        color: PdfColors.blue900,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (logoImage != null) ...[
                  pw.Container(
                    width: 44,
                    height: 44,
                    margin: const pw.EdgeInsets.only(right: 10),
                    child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                  ),
                ],
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        bizName,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (bizPhone.isNotEmpty)
                        pw.Text(
                          'Ph: $bizPhone',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 9,
                          ),
                        ),
                      if (bizAddress.isNotEmpty)
                        pw.Text(
                          bizAddress,
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 9,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                isReceiptMode ? 'PAYMENT RECEIPT' : 'SALES INVOICE',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Bill No: $invoiceNumber',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                dateStr,
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCustomerBlock({
    required String customerName,
    required String customerPhone,
    required String customerAddress,
    required String paymentMethod,
    required String paymentStatus,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Bill To:',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  customerName,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (customerPhone.isNotEmpty)
                  pw.Text(
                    'Mobile: $customerPhone',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                if (customerAddress.isNotEmpty)
                  pw.Text(
                    customerAddress,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Status: $paymentStatus',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.Text(
                'Method: $paymentMethod',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _summaryRow(String label, String value, {bool bold = false}) {
    return PaddingRow(label: label, value: value, bold: bold);
  }
}

class PaddingRow extends pw.StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  PaddingRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  pw.Widget build(pw.Context context) {
    final style = pw.TextStyle(
      fontSize: bold ? 10 : 9,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ],
      ),
    );
  }
}
