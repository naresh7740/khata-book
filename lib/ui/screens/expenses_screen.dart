import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/expense.dart';
import '../../data/models/invoice.dart';
import '../../providers/app_provider.dart';
import 'expense_form_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _search = '';

  Future<void> _recordPaymentDialog(Expense exp) async {
    final l10n = AppLocalizations.of(context);
    final amtCtrl = TextEditingController();
    PaymentMethod method = exp.paymentMethod;
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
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
                  controller: amtCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.get('paidAmount'),
                    hintText: CurrencyFormatter.formatPaise(exp.pendingPaise),
                  ),
                  validator: (v) {
                    final p = CurrencyFormatter.parseRupeesToPaise(v ?? '');
                    if (p == null || p <= 0) return l10n.get('invalidAmount');
                    if (p > exp.pendingPaise) return l10n.get('overpaymentError');
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PaymentMethod>(
                  value: method,
                  decoration:
                      InputDecoration(labelText: l10n.get('paymentMethod')),
                  items: PaymentMethod.values
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(l10n.get(m.name)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => method = v);
                  },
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

    if (ok == true && mounted) {
      final paise = CurrencyFormatter.parseRupeesToPaise(amtCtrl.text) ?? 0;
      await context.read<AppProvider>().recordExpensePayment(
            expenseId: exp.id!,
            amountPaise: paise,
            method: method,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.get('paymentRecorded'))),
        );
      }
    }
  }

  void _showDetails(Expense exp) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                exp.title,
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('${exp.category} • ${DateFormat('dd MMM yyyy').format(exp.expenseDate)}'),
              const SizedBox(height: 12),
              Text('${l10n.get('total')}: ${CurrencyFormatter.formatPaise(exp.amountPaise)}'),
              Text('${l10n.get('paidAmount')}: ${CurrencyFormatter.formatPaise(exp.paidPaise)}'),
              Text('${l10n.get('balanceDue')}: ${CurrencyFormatter.formatPaise(exp.pendingPaise)}'),
              if (exp.notes != null && exp.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(exp.notes!),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (exp.pendingPaise > 0)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _recordPaymentDialog(exp);
                        },
                        icon: const Icon(Icons.payments_outlined),
                        label: Text(l10n.get('recordPayment')),
                      ),
                    ),
                  if (exp.pendingPaise > 0) const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      await context.read<AppProvider>().voidExpense(exp.id!);
                    },
                    icon: const Icon(Icons.block),
                    label: Text(l10n.get('voidExpense')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final q = _search.trim().toLowerCase();
    final list = provider.expenses
        .where((e) =>
            q.isEmpty ||
            e.title.toLowerCase().contains(q) ||
            e.category.toLowerCase().contains(q))
        .toList();

    final totalPaise =
        provider.expenses.fold<int>(0, (s, e) => s + e.amountPaise);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.get('expenses'))),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ExpStat(
                    l10n.get('today'),
                    CurrencyFormatter.formatPaise(provider.todayExpensesPaise),
                  ),
                  _ExpStat(
                    l10n.get('thisMonth'),
                    CurrencyFormatter.formatPaise(
                        provider.thisMonthExpensesPaise),
                  ),
                  _ExpStat(
                    l10n.get('total'),
                    CurrencyFormatter.formatPaise(totalPaise),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: l10n.get('search'),
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(l10n.get('noExpenses')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: list.length,
                    itemBuilder: (context, idx) {
                      final exp = list[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => _showDetails(exp),
                          title: Text(
                            exp.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${exp.category} • ${DateFormat('dd MMM yyyy').format(exp.expenseDate)}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.formatPaise(exp.amountPaise),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              Text(
                                l10n.get(exp.status.name),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: exp.status == ExpenseStatus.paid
                                      ? AppTheme.jamaColor
                                      : AppTheme.udharColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ExpenseFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: Text(l10n.get('addExpense')),
      ),
    );
  }
}

class _ExpStat extends StatelessWidget {
  final String label;
  final String value;

  const _ExpStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
