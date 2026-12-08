import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/database_helper.dart';
import '../../data/models/khata_transaction.dart';
import '../../data/models/party.dart';
import '../../providers/app_provider.dart';

class AddTransactionScreen extends StatefulWidget {
  final Party party;
  final TransactionType initialType;

  const AddTransactionScreen({
    super.key,
    required this.party,
    required this.initialType,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late TransactionType _type;
  DateTime _selectedDate = DateTime.now();
  late final String _clientTxnId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _clientTxnId = const Uuid().v4();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    final paise = CurrencyFormatter.parseRupeesToPaise(_amountCtrl.text);
    if (paise == null || paise <= 0) return;

    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context);

    try {
      final txn = KhataTransaction(
        clientTxnId: _clientTxnId,
        partyId: widget.party.id!,
        type: _type,
        amountPaise: paise,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        timestamp: _selectedDate,
        createdAt: DateTime.now(),
      );
      await context.read<AppProvider>().addTransaction(txn);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DuplicateTransactionException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('duplicateTxnError'))),
      );
      setState(() => _saving = false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isUdhar = _type == TransactionType.udhar;
    final activeColor = isUdhar ? AppTheme.udharColor : AppTheme.jamaColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.party.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<TransactionType>(
                segments: [
                  ButtonSegment(
                    value: TransactionType.udhar,
                    label: Text(l10n.get('udhar')),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment(
                    value: TransactionType.jama,
                    label: Text(l10n.get('jama')),
                    icon: const Icon(Icons.arrow_downward),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (set) {
                  setState(() => _type = set.first);
                },
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: activeColor,
                    ),
                decoration: InputDecoration(
                  labelText: l10n.get('amount'),
                  prefixText: '₹ ',
                ),
                validator: (val) {
                  final paise = CurrencyFormatter.parseRupeesToPaise(val ?? '');
                  if (paise == null || paise <= 0) {
                    return l10n.get('enterValidAmount');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  labelText: l10n.get('noteOptional'),
                  prefixIcon: const Icon(Icons.note_alt_outlined),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                leading: const Icon(Icons.calendar_today),
                title: Text(l10n.get('date')),
                subtitle: Text(DateFormat('dd MMM yyyy').format(_selectedDate)),
                onTap: _pickDate,
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: activeColor),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(l10n.get('saveTransaction')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
