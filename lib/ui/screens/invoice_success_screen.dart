import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/pdf_invoice_generator.dart';
import '../../core/utils/sms_helper.dart';
import '../../data/models/invoice.dart';
import '../../data/models/party.dart';
import '../../providers/app_provider.dart';
import 'invoice_form_screen.dart';

class InvoiceSuccessScreen extends StatefulWidget {
  final Invoice invoice;
  final Party? customer;

  const InvoiceSuccessScreen({
    super.key,
    required this.invoice,
    this.customer,
  });

  @override
  State<InvoiceSuccessScreen> createState() => _InvoiceSuccessScreenState();
}

class _InvoiceSuccessScreenState extends State<InvoiceSuccessScreen> {
  bool _autoSmsAttempted = false;
  Uint8List? _cachedPdfBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handlePostFinalization();
    });
  }

  Future<void> _handlePostFinalization() async {
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;

    if (settings.autoGeneratePdf) {
      await _ensurePdfBytes();
    }

    if (settings.autoOpenSms && !_autoSmsAttempted && mounted) {
      _autoSmsAttempted = true;
      await _launchSmsDirect();
    }
  }

  Future<Uint8List> _ensurePdfBytes({bool isReceiptMode = false}) async {
    if (!isReceiptMode && _cachedPdfBytes != null) {
      return _cachedPdfBytes!;
    }
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;
    final bytes = await PdfInvoiceGenerator.generateInvoicePdf(
      invoice: widget.invoice,
      businessProfile: provider.businessProfile,
      customer: widget.customer,
      thankYouMessage: settings.thankYouMessage,
      logoPath: settings.businessLogoPath,
      isReceiptMode: isReceiptMode,
    );
    if (!isReceiptMode) {
      _cachedPdfBytes = bytes;
    }
    return bytes;
  }

  String _buildSmsText() {
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    return SmsHelper.buildSmsMessage(
      invoice: widget.invoice,
      businessName: bizName,
      languageCode: settings.defaultSmsLanguage,
      customTemplate: settings.customSmsTemplate,
      thankYouMessage: settings.thankYouMessage,
    );
  }

  Future<void> _launchSmsDirect() async {
    final l10n = AppLocalizations.of(context);
    final result = await SmsHelper.openSmsComposer(
      rawPhone: widget.customer?.phone,
      message: _buildSmsText(),
    );
    if (!mounted) return;
    if (!result.launched && result.errorKey != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get(result.errorKey!))),
      );
    }
  }

  Future<void> _openSmsEditorAndSend() async {
    final l10n = AppLocalizations.of(context);
    final ctrl = TextEditingController(text: _buildSmsText());
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('sendSmsToCustomer')),
        content: TextField(
          controller: ctrl,
          maxLines: 8,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.get('cancel')),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.sms_outlined),
            label: Text(l10n.get('sendSmsToCustomer')),
          ),
        ],
      ),
    );
    if (send == true && mounted) {
      final result = await SmsHelper.openSmsComposer(
        rawPhone: widget.customer?.phone,
        message: ctrl.text,
      );
      if (!mounted) return;
      if (!result.launched && result.errorKey != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.get(result.errorKey!))),
        );
      }
    }
  }

  Future<void> _previewOrPrintPdf({bool isReceiptMode = false}) async {
    final bytes = await _ensurePdfBytes(isReceiptMode: isReceiptMode);
    if (!mounted) return;
    final bizName =
        context.read<AppProvider>().businessProfile?.businessName ?? 'BizKhata';
    final name = PdfInvoiceGenerator.buildFileName(widget.invoice, bizName);
    await Printing.layoutPdf(
      name: name,
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _downloadPdf() async {
    final l10n = AppLocalizations.of(context);
    final bytes = await _ensurePdfBytes();
    if (!mounted) return;
    final bizName =
        context.read<AppProvider>().businessProfile?.businessName ?? 'BizKhata';
    final name = PdfInvoiceGenerator.buildFileName(widget.invoice, bizName);
    final file = await PdfInvoiceGenerator.savePdfToFile(
      bytes: bytes,
      fileName: name,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${l10n.get('pdfSaved')}: ${file.path}')),
    );
  }

  Future<void> _sharePdf() async {
    final bytes = await _ensurePdfBytes();
    if (!mounted) return;
    final bizName =
        context.read<AppProvider>().businessProfile?.businessName ?? 'BizKhata';
    final name = PdfInvoiceGenerator.buildFileName(widget.invoice, bizName);
    final file = await PdfInvoiceGenerator.savePdfToFile(
      bytes: bytes,
      fileName: name,
    );
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '${widget.invoice.invoiceNumber} - $bizName',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inv = widget.invoice;

    return Scaffold(
      appBar: AppBar(
        title: Text(inv.invoiceNumber),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppTheme.jamaColor,
                  size: 64,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.get('invoiceCreatedSuccess'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _InfoRow(l10n.get('invoiceNumber'), inv.invoiceNumber),
                  _InfoRow(l10n.get('customers'), inv.customerName),
                  if (widget.customer?.phone != null &&
                      widget.customer!.phone.isNotEmpty)
                    _InfoRow(l10n.get('phone'), widget.customer!.phone),
                  const Divider(height: 20),
                  _InfoRow(
                    l10n.get('total'),
                    CurrencyFormatter.formatPaise(inv.totalPaise),
                    bold: true,
                  ),
                  _InfoRow(
                    l10n.get('paidAmount'),
                    CurrencyFormatter.formatPaise(inv.paidPaise),
                  ),
                  _InfoRow(
                    l10n.get('balanceDue'),
                    CurrencyFormatter.formatPaise(inv.balanceDuePaise),
                    bold: true,
                  ),
                  _InfoRow(
                    l10n.get('paymentMethod'),
                    '${l10n.get(inv.paymentMethod.name)} (${l10n.get(inv.paymentStatus.name)})',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _openSmsEditorAndSend,
            icon: const Icon(Icons.sms_outlined),
            label: Text(l10n.get('sendSmsToCustomer')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _previewOrPrintPdf(),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(l10n.get('previewPdf')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _downloadPdf,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.get('downloadPdf')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _sharePdf,
                  icon: const Icon(Icons.share_outlined),
                  label: Text(l10n.get('sharePdf')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _previewOrPrintPdf(),
                  icon: const Icon(Icons.print_outlined),
                  label: Text(l10n.get('printBill')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _previewOrPrintPdf(isReceiptMode: true),
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(l10n.get('generatePaymentReceipt')),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const InvoiceFormScreen(),
                      ),
                    );
                  },
                  child: Text(l10n.get('createNewInvoice')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(l10n.get('backToBills')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _InfoRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
