import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/invoice.dart';
import '../../providers/app_provider.dart';

class HistoricalReconciliationScreen extends StatefulWidget {
  const HistoricalReconciliationScreen({super.key});

  @override
  State<HistoricalReconciliationScreen> createState() =>
      _HistoricalReconciliationScreenState();
}

class _HistoricalReconciliationScreenState
    extends State<HistoricalReconciliationScreen> {
  late Future<List<Invoice>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = context.read<AppProvider>().getUnlinkedFinalizedInvoices();
  }

  Future<void> _confirmAndLink(Invoice inv) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('linkToKhata')),
        content: Text(
          '${inv.invoiceNumber} • ${inv.customerName}\n'
          '${l10n.get('total')}: ${CurrencyFormatter.formatPaise(inv.totalPaise)}\n'
          '${l10n.get('paidAmount')}: ${CurrencyFormatter.formatPaise(inv.paidPaise)}\n'
          '${l10n.get('balanceDue')}: ${CurrencyFormatter.formatPaise(inv.balanceDuePaise)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.get('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.get('linkToKhata')),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<AppProvider>().linkHistoricalInvoiceToKhata(inv.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('invoiceLinkedSuccess'))),
      );
      setState(_reload);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.get('historicalReconciliation')),
      ),
      body: FutureBuilder<List<Invoice>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.get('allInvoicesLinked'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, idx) {
              final inv = list[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    '${inv.invoiceNumber} • ${inv.customerName}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${DateFormat('dd MMM yyyy').format(inv.invoiceDate)} • '
                    '${l10n.get('total')}: ${CurrencyFormatter.formatPaise(inv.totalPaise)} • '
                    '${l10n.get('balanceDue')}: ${CurrencyFormatter.formatPaise(inv.balanceDuePaise)}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () => _confirmAndLink(inv),
                    child: Text(l10n.get('linkToKhata')),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
