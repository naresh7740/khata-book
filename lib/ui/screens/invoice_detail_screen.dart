import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/pdf_invoice_generator.dart';
import '../../core/utils/sms_helper.dart';
import '../../data/models/invoice.dart';
import '../../data/models/invoice_payment.dart';
import '../../data/models/party.dart';
import '../../providers/app_provider.dart';
import 'invoice_form_screen.dart';

class InvoiceDetailScreen extends StatelessWidget {
  final int invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  Future<void> _recordPaymentDialog(
    BuildContext context,
    Invoice invoice,
  ) async {
    final l10n = AppLocalizations.of(context);
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    PaymentMethod method = invoice.paymentMethod;
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.get('recordPayment')),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.get('paidAmount'),
                    hintText:
                        CurrencyFormatter.formatPaise(invoice.balanceDuePaise),
                  ),
                  validator: (v) {
                    final paise = CurrencyFormatter.parseRupeesToPaise(v ?? '');
                    if (paise == null || paise <= 0) {
                      return l10n.get('invalidPrice');
                    }
                    if (paise > invoice.balanceDuePaise) {
                      return l10n.get('overpaymentError');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PaymentMethod>(
                  value: method,
                  decoration: InputDecoration(
                    labelText: l10n.get('paymentMethod'),
                  ),
                  items: PaymentMethod.values
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(l10n.get(m.name)),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => method = val);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.get('noteOptional'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.get('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: Text(l10n.get('save')),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      final paise = CurrencyFormatter.parseRupeesToPaise(amountCtrl.text) ?? 0;
      await context.read<AppProvider>().recordInvoicePayment(
            invoice.id!,
            paise,
            method,
            notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.get('paymentRecorded'))),
        );
      }
    }
  }

  Future<void> _previewOrPrintPdf(
    BuildContext context,
    Invoice invoice,
    Party? customer, {
    bool isReceiptMode = false,
  }) async {
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;
    final bytes = await PdfInvoiceGenerator.generateInvoicePdf(
      invoice: invoice,
      businessProfile: provider.businessProfile,
      customer: customer,
      thankYouMessage: settings.thankYouMessage,
      logoPath: settings.businessLogoPath,
      isReceiptMode: isReceiptMode,
    );
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final name = PdfInvoiceGenerator.buildFileName(invoice, bizName);
    await Printing.layoutPdf(name: name, onLayout: (_) async => bytes);
  }

  Future<void> _downloadPdf(
    BuildContext context,
    Invoice invoice,
    Party? customer,
  ) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;
    final bytes = await PdfInvoiceGenerator.generateInvoicePdf(
      invoice: invoice,
      businessProfile: provider.businessProfile,
      customer: customer,
      thankYouMessage: settings.thankYouMessage,
      logoPath: settings.businessLogoPath,
    );
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final name = PdfInvoiceGenerator.buildFileName(invoice, bizName);
    final file = await PdfInvoiceGenerator.savePdfToFile(
      bytes: bytes,
      fileName: name,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${l10n.get('pdfSaved')}: ${file.path}')),
    );
  }

  Future<void> _sharePdf(
    BuildContext context,
    Invoice invoice,
    Party? customer,
  ) async {
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;
    final bytes = await PdfInvoiceGenerator.generateInvoicePdf(
      invoice: invoice,
      businessProfile: provider.businessProfile,
      customer: customer,
      thankYouMessage: settings.thankYouMessage,
      logoPath: settings.businessLogoPath,
    );
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final name = PdfInvoiceGenerator.buildFileName(invoice, bizName);
    final file = await PdfInvoiceGenerator.savePdfToFile(
      bytes: bytes,
      fileName: name,
    );
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '${invoice.invoiceNumber} - $bizName',
    );
  }

  Future<void> _sendSms(
    BuildContext context,
    Invoice invoice,
    Party? customer,
  ) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final settings = provider.billingSettings;
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final msg = SmsHelper.buildSmsMessage(
      invoice: invoice,
      businessName: bizName,
      languageCode: settings.defaultSmsLanguage,
      customTemplate: settings.customSmsTemplate,
      thankYouMessage: settings.thankYouMessage,
    );
    final ctrl = TextEditingController(text: msg);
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
    if (send == true && context.mounted) {
      final result = await SmsHelper.openSmsComposer(
        rawPhone: customer?.phone,
        message: ctrl.text,
      );
      if (!context.mounted) return;
      if (!result.launched && result.errorKey != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.get(result.errorKey!))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final matches = provider.invoices.where((i) => i.id == invoiceId);

    if (matches.isNotEmpty) {
      return _buildDetailScaffold(context, l10n, provider, matches.first);
    }

    return FutureBuilder<Invoice?>(
      future: provider.getInvoiceById(invoiceId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.get('invoiceDetails'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final inv = snapshot.data;
        if (inv == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.get('invoiceDetails'))),
            body: Center(child: Text(l10n.get('noInvoices'))),
          );
        }
        return _buildDetailScaffold(context, l10n, provider, inv);
      },
    );
  }

  Widget _buildDetailScaffold(
    BuildContext context,
    AppLocalizations l10n,
    AppProvider provider,
    Invoice invoice,
  ) {
    final bizName = provider.businessProfile?.businessName ?? l10n.get('appName');
    final custMatches =
        provider.customers.where((c) => c.id == invoice.customerId);
    final customer = custMatches.isNotEmpty ? custMatches.first : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(invoice.invoiceNumber),
        actions: [
          if (invoice.status == InvoiceStatus.draft)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.get('editDraftInvoice'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InvoiceFormScreen(draftInvoice: invoice),
                  ),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          bizName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        label: Text(l10n.get(invoice.status.name)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.get('nonGstNote'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Divider(height: 20),
                  _RowItem(l10n.get('invoiceNumber'), invoice.invoiceNumber),
                  _RowItem(
                    l10n.get('invoiceDate'),
                    DateFormat('dd MMM yyyy').format(invoice.invoiceDate),
                  ),
                  _RowItem(l10n.get('customers'), invoice.customerName),
                  if (customer != null && customer.phone.isNotEmpty)
                    _RowItem(l10n.get('phone'), customer.phone),
                  _RowItem(
                    l10n.get('paymentMethod'),
                    l10n.get(invoice.paymentMethod.name),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...invoice.items.map((item) {
                    final qtyStr = item.quantity == item.quantity.roundToDouble()
                        ? item.quantity.toInt().toString()
                        : item.quantity.toStringAsFixed(2);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '$qtyStr ${item.unit} × ${CurrencyFormatter.formatPaise(item.unitPricePaise)}'
                                  '${item.discountPaise > 0 ? ' (-${CurrencyFormatter.formatPaise(item.discountPaise)})' : ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatPaise(item.lineTotalPaise),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 20),
                  _RowItem(
                    l10n.get('subtotal'),
                    CurrencyFormatter.formatPaise(invoice.subtotalPaise),
                  ),
                  if (invoice.discountPaise > 0)
                    _RowItem(
                      l10n.get('discount'),
                      '-${CurrencyFormatter.formatPaise(invoice.discountPaise)}',
                    ),
                  _RowItem(
                    l10n.get('total'),
                    CurrencyFormatter.formatPaise(invoice.totalPaise),
                    isBold: true,
                  ),
                  _RowItem(
                    l10n.get('paidAmount'),
                    CurrencyFormatter.formatPaise(invoice.paidPaise),
                    valueColor: AppTheme.jamaColor,
                  ),
                  _RowItem(
                    l10n.get('balanceDue'),
                    CurrencyFormatter.formatPaise(invoice.balanceDuePaise),
                    valueColor: invoice.balanceDuePaise > 0
                        ? AppTheme.udharColor
                        : AppTheme.jamaColor,
                    isBold: true,
                  ),
                ],
              ),
            ),
          ),
          if (invoice.notes != null && invoice.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(invoice.notes!),
              ),
            ),
          ],
          if (invoice.status == InvoiceStatus.finalized) ...[
            const SizedBox(height: 16),
            FutureBuilder<List<InvoicePayment>>(
              future: provider.getInvoicePayments(invoice.id!),
              builder: (context, snap) {
                final payments = snap.data ?? [];
                if (payments.isEmpty) return const SizedBox.shrink();
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.get('paymentHistory'),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...payments.map((p) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${CurrencyFormatter.formatPaise(p.amountPaise)} • ${l10n.get(p.paymentMethod.name)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${DateFormat('dd MMM yyyy, hh:mm a').format(p.paymentDate)}'
                                '${p.notes != null && p.notes!.isNotEmpty ? ' • ${p.notes}' : ''}',
                              ),
                            )),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (invoice.balanceDuePaise > 0) ...[
              FilledButton.icon(
                onPressed: () => _recordPaymentDialog(context, invoice),
                icon: const Icon(Icons.payments_outlined),
                label: Text(l10n.get('recordPayment')),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _previewOrPrintPdf(context, invoice, customer),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l10n.get('reprintBill')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _downloadPdf(context, invoice, customer),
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
                    onPressed: () => _sharePdf(context, invoice, customer),
                    icon: const Icon(Icons.share_outlined),
                    label: Text(l10n.get('sharePdf')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendSms(context, invoice, customer),
                    icon: const Icon(Icons.sms_outlined),
                    label: Text(l10n.get('sendSmsToCustomer')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _previewOrPrintPdf(
                      context,
                      invoice,
                      customer,
                      isReceiptMode: true,
                    ),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text(l10n.get('generatePaymentReceipt')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              InvoiceFormScreen(templateInvoice: invoice),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_outlined),
                    label: Text(l10n.get('createSimilarInvoice')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RowItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _RowItem(
    this.label,
    this.value, {
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          color: valueColor,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: style),
        ],
      ),
    );
  }
}
