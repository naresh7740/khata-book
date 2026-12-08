import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/database_helper.dart';
import '../../data/models/invoice.dart';
import '../../data/models/party.dart';
import '../../data/models/product.dart';
import '../../providers/app_provider.dart';
import 'invoice_success_screen.dart';

class InvoiceFormScreen extends StatefulWidget {
  final Invoice? draftInvoice;
  final Invoice? templateInvoice;

  const InvoiceFormScreen({
    super.key,
    this.draftInvoice,
    this.templateInvoice,
  });

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final String _clientInvoiceId;
  String _invoiceNumber = '';
  Party? _selectedCustomer;
  DateTime _invoiceDate = DateTime.now();
  final List<InvoiceItem> _items = [];
  late final TextEditingController _discountController;
  late final TextEditingController _paidController;
  late final TextEditingController _notesController;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _isSaving = false;

  bool get _isEditingDraft => widget.draftInvoice != null;

  @override
  void initState() {
    super.initState();
    final draft = widget.draftInvoice;
    final template = widget.templateInvoice;
    final source = draft ?? template;
    _clientInvoiceId = draft?.clientInvoiceId ?? const Uuid().v4();
    _invoiceNumber = draft?.invoiceNumber ?? '';
    _invoiceDate = draft?.invoiceDate ?? DateTime.now();
    if (source != null) {
      _items.addAll(source.items.map((e) => e.copyWith(id: null, invoiceId: null)));
      _paymentMethod = source.paymentMethod;
    }
    _discountController = TextEditingController(
      text: source != null && source.discountPaise > 0
          ? _paiseToInput(source.discountPaise)
          : '',
    );
    _paidController = TextEditingController(
      text: draft != null && draft.paidPaise > 0
          ? _paiseToInput(draft.paidPaise)
          : '',
    );
    _notesController = TextEditingController(text: source?.notes ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initAsync();
    });
  }

  Future<void> _initAsync() async {
    final provider = context.read<AppProvider>();
    final source = widget.draftInvoice ?? widget.templateInvoice;
    if (source != null) {
      final match = provider.customers.where((c) => c.id == source.customerId);
      if (match.isNotEmpty) {
        setState(() => _selectedCustomer = match.first);
      }
    }
    if (!_isEditingDraft) {
      final nextNo = await provider.generateNextInvoiceNumber();
      if (mounted) {
        setState(() => _invoiceNumber = nextNo);
      }
    }
  }

  String _paiseToInput(int paise) {
    final rupees = paise ~/ 100;
    final rem = paise % 100;
    if (rem == 0) return rupees.toString();
    return '$rupees.${rem.toString().padLeft(2, '0')}';
  }

  int get _subtotalPaise =>
      _items.fold(0, (sum, item) => sum + item.lineTotalPaise);

  int get _invoiceDiscountPaise =>
      CurrencyFormatter.parseRupeesToPaise(_discountController.text) ?? 0;

  int get _totalPaise {
    final total = _subtotalPaise - _invoiceDiscountPaise;
    return total < 0 ? 0 : total;
  }

  @override
  void dispose() {
    _discountController.dispose();
    _paidController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _invoiceDate = picked);
    }
  }

  Future<void> _addItemDialog() async {
    final l10n = AppLocalizations.of(context);
    final products =
        context.read<AppProvider>().products.where((p) => !p.isArchived).toList();
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('noProducts'))),
      );
      return;
    }

    Product selected = products.first;
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl =
        TextEditingController(text: _paiseToInput(selected.sellingPricePaise));
    final discCtrl = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final added = await showDialog<InvoiceItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.get('addItem')),
          content: Form(
            key: dialogFormKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Product>(
                    value: selected,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.get('selectProduct'),
                    ),
                    items: products
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text(
                                '${p.name} (${p.unit})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setDialogState(() {
                        selected = val;
                        priceCtrl.text = _paiseToInput(val.sellingPricePaise);
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: '${l10n.get('quantity')} (${selected.unit})',
                          ),
                          validator: (v) {
                            final q = double.tryParse((v ?? '').trim());
                            if (q == null || q <= 0) return '> 0';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: l10n.get('sellingPrice'),
                          ),
                          validator: (v) {
                            final p = CurrencyFormatter.parseRupeesToPaise(v ?? '');
                            if (p == null || p < 0) {
                              return l10n.get('invalidPrice');
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: discCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('discount'),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final d = CurrencyFormatter.parseRupeesToPaise(v);
                      if (d == null || d < 0) return l10n.get('invalidPrice');
                      final q = double.tryParse(qtyCtrl.text.trim()) ?? 0.0;
                      final p = CurrencyFormatter.parseRupeesToPaise(priceCtrl.text) ?? 0;
                      if (d > (q * p).round()) return l10n.get('invalidDiscount');
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.get('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (!dialogFormKey.currentState!.validate()) return;
                final q = double.parse(qtyCtrl.text.trim());
                final p =
                    CurrencyFormatter.parseRupeesToPaise(priceCtrl.text) ?? 0;
                final d = discCtrl.text.trim().isEmpty
                    ? 0
                    : (CurrencyFormatter.parseRupeesToPaise(discCtrl.text) ?? 0);
                Navigator.of(ctx).pop(
                  InvoiceItem(
                    productId: selected.id,
                    productName: selected.name,
                    unit: selected.unit,
                    quantity: q,
                    unitPricePaise: p,
                    purchasePricePaise: selected.purchasePricePaise,
                    discountPaise: d,
                  ),
                );
              },
              child: Text(l10n.get('add')),
            ),
          ],
        ),
      ),
    );

    if (added != null) {
      setState(() => _items.add(added));
    }
  }

  Future<void> _save(InvoiceStatus status) async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context);

    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('selectCustomerError'))),
      );
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('addAtLeastOneItem'))),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final paidPaise = _paidController.text.trim().isEmpty
        ? 0
        : (CurrencyFormatter.parseRupeesToPaise(_paidController.text) ?? 0);

    if (paidPaise > _totalPaise) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('overpaymentError'))),
      );
      return;
    }

    setState(() => _isSaving = true);
    final provider = context.read<AppProvider>();

    try {
      final invoice = Invoice(
        id: widget.draftInvoice?.id,
        clientInvoiceId: _clientInvoiceId,
        invoiceNumber: _invoiceNumber.isEmpty
            ? await provider.generateNextInvoiceNumber()
            : _invoiceNumber,
        customerId: _selectedCustomer!.id!,
        customerName: _selectedCustomer!.name,
        invoiceDate: _invoiceDate,
        status: status,
        subtotalPaise: _subtotalPaise,
        discountPaise: _invoiceDiscountPaise,
        totalPaise: _totalPaise,
        paidPaise: paidPaise,
        paymentMethod: _paymentMethod,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        items: List.unmodifiable(_items),
      );

      if (_isEditingDraft) {
        await provider.updateDraftInvoice(invoice);
      } else {
        await provider.createInvoice(invoice);
      }

      if (!mounted) return;
      if (status == InvoiceStatus.finalized) {
        final saved = provider.invoices.firstWhere(
          (i) => i.clientInvoiceId == _clientInvoiceId,
          orElse: () => invoice,
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => InvoiceSuccessScreen(
              invoice: saved,
              customer: _selectedCustomer,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.get('invoiceSaved'))),
        );
        Navigator.of(context).pop(true);
      }
    } on InsufficientStockException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } on DuplicateInvoiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final customers = context.watch<AppProvider>().customers;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditingDraft
              ? l10n.get('editDraftInvoice')
              : l10n.get('createInvoice'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          key: const Key('invoice_form_list_view'),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${l10n.get('invoiceNumber')}: ${_invoiceNumber.isEmpty ? '...' : _invoiceNumber}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(DateFormat('dd MMM yyyy').format(_invoiceDate)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Party>(
              value: _selectedCustomer,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.get('selectCustomer'),
                prefixIcon: const Icon(Icons.person_outline),
              ),
              items: customers
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(c.name, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedCustomer = val),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.get('addItem'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _addItemDialog,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.get('addItem')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._items.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final qtyStr = item.quantity == item.quantity.roundToDouble()
                  ? item.quantity.toInt().toString()
                  : item.quantity.toStringAsFixed(2);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(item.productName),
                  subtitle: Text(
                    '$qtyStr ${item.unit} × ${CurrencyFormatter.formatPaise(item.unitPricePaise)}'
                    '${item.discountPaise > 0 ? ' (-${CurrencyFormatter.formatPaise(item.discountPaise)})' : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        CurrencyFormatter.formatPaise(item.lineTotalPaise),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => setState(() => _items.removeAt(idx)),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _discountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('discount'),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final d = CurrencyFormatter.parseRupeesToPaise(v);
                      if (d == null || d < 0) return l10n.get('invalidPrice');
                      if (d > _subtotalPaise) {
                        return l10n.get('invalidDiscount');
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _paidController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('paidAmount'),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final p = CurrencyFormatter.parseRupeesToPaise(v);
                      if (p == null || p < 0) return l10n.get('invalidPrice');
                      if (p > _totalPaise) return l10n.get('overpaymentError');
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PaymentMethod>(
              value: _paymentMethod,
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
                if (val != null) setState(() => _paymentMethod = val);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.get('noteOptional'),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10n.get('subtotal')),
                        Text(CurrencyFormatter.formatPaise(_subtotalPaise)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.get('total'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          CurrencyFormatter.formatPaise(_totalPaise),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => _save(InvoiceStatus.draft),
                    child: Text(l10n.get('saveDraft')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('finalize_invoice_button'),
                    onPressed:
                        _isSaving ? null : () => _save(InvoiceStatus.finalized),
                    child: Text(l10n.get('finalizeInvoice')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
