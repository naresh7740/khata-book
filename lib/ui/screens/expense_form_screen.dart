import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/expense.dart';
import '../../data/models/invoice.dart';
import '../../providers/app_provider.dart';

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  static const List<String> _defaultCategories = [
    'Shop Rent',
    'Electricity Bill',
    'Water Bill',
    'Staff Salary',
    'Transport',
    'Fuel',
    'Internet and Mobile',
    'Office Supplies',
    'Packaging',
    'Maintenance',
    'Marketing',
    'Cleaning',
    'Bank Charges',
    'Professional Fees',
    'Other Expenses',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _paidCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late final String _clientExpenseId;
  String _category = _defaultCategories.first;
  DateTime _expenseDate = DateTime.now();
  PaymentMethod _method = PaymentMethod.cash;
  List<String> _categories = List.from(_defaultCategories);
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _clientExpenseId = const Uuid().v4();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final custom =
          await context.read<AppProvider>().getCustomExpenseCategories();
      if (mounted && custom.isNotEmpty) {
        setState(() {
          _categories = {..._defaultCategories, ...custom}.toList();
        });
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _paidCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _expenseDate = picked);
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final amountPaise =
        CurrencyFormatter.parseRupeesToPaise(_amountCtrl.text) ?? 0;
    final paidPaise = _paidCtrl.text.trim().isEmpty
        ? amountPaise
        : (CurrencyFormatter.parseRupeesToPaise(_paidCtrl.text) ?? 0);

    if (paidPaise > amountPaise) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('overpaymentError'))),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final expense = Expense(
        clientExpenseId: _clientExpenseId,
        title: _titleCtrl.text.trim(),
        category: _category,
        amountPaise: amountPaise,
        paidPaise: paidPaise,
        paymentMethod: _method,
        expenseDate: _expenseDate,
        referenceNumber:
            _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        notes:
            _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      await context.read<AppProvider>().addExpense(expense);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('expenseSaved'))),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.get('addExpense'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.get('expenseTitle'),
                prefixIcon: const Icon(Icons.receipt_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.get('enterExpenseTitle')
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: InputDecoration(
                labelText: l10n.get('category'),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('amount'),
                      prefixIcon: const Icon(Icons.currency_rupee),
                    ),
                    validator: (v) {
                      final p = CurrencyFormatter.parseRupeesToPaise(v ?? '');
                      if (p == null || p <= 0) return l10n.get('invalidAmount');
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _paidCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('paidAmount'),
                      hintText: l10n.get('fullIfEmpty'),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final p = CurrencyFormatter.parseRupeesToPaise(v);
                      if (p == null || p < 0) return l10n.get('invalidPrice');
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<PaymentMethod>(
                    value: _method,
                    decoration:
                        InputDecoration(labelText: l10n.get('paymentMethod')),
                    items: PaymentMethod.values
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(l10n.get(m.name)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _method = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(DateFormat('dd MMM yyyy').format(_expenseDate)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _refCtrl,
              decoration: InputDecoration(
                labelText: l10n.get('referenceNumber'),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.get('noteOptional'),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.get('save')),
            ),
          ],
        ),
      ),
    );
  }
}
