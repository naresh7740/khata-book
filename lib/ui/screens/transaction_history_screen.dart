import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/khata_transaction.dart';
import '../../providers/app_provider.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  TransactionType? _filter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final txns = context.watch<AppProvider>().allTransactions;
    final filtered = _filter == null
        ? txns
        : txns.where((t) => t.type == _filter).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<TransactionType?>(
            segments: [
              ButtonSegment(value: null, label: Text(l10n.get('all'))),
              ButtonSegment(
                  value: TransactionType.udhar, label: Text(l10n.get('udhar'))),
              ButtonSegment(
                  value: TransactionType.jama, label: Text(l10n.get('jama'))),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(l10n.get('noTransactions')))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final t = filtered[index];
                    final isUdhar = t.type == TransactionType.udhar;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            (isUdhar ? AppTheme.udharColor : AppTheme.jamaColor)
                                .withOpacity(0.12),
                        child: Icon(
                          isUdhar ? Icons.arrow_upward : Icons.arrow_downward,
                          color: isUdhar
                              ? AppTheme.udharColor
                              : AppTheme.jamaColor,
                        ),
                      ),
                      title: Text(
                        t.partyName ?? 'Party #${t.partyId}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${DateFormat('dd MMM yyyy').format(t.timestamp)}${t.note != null ? ' • ${t.note}' : ''}',
                      ),
                      trailing: Text(
                        CurrencyFormatter.formatPaise(t.amountPaise),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isUdhar
                              ? AppTheme.udharColor
                              : AppTheme.jamaColor,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
