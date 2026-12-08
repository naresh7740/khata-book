import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/khata_transaction.dart';
import '../../data/models/party.dart';
import '../../providers/app_provider.dart';
import 'account_statement_screen.dart';
import 'add_transaction_screen.dart';
import 'invoice_detail_screen.dart';

class PartyDetailScreen extends StatefulWidget {
  final Party party;

  const PartyDetailScreen({super.key, required this.party});

  @override
  State<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  Party? _party;
  List<KhataTransaction> _transactions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _party = widget.party;
    _loadData();
  }

  Future<void> _loadData() async {
    final provider = context.read<AppProvider>();
    final updatedParty = await provider.getPartyById(widget.party.id!);
    final txns = await provider.getPartyTransactions(widget.party.id!);
    if (!mounted) return;
    setState(() {
      _party = updatedParty ?? _party;
      _transactions = txns;
      _loading = false;
    });
  }

  String _buildStatementText(AppLocalizations l10n) {
    final party = _party!;
    final business = context.read<AppProvider>().businessProfile;
    final bizName = business?.businessName ?? 'BizKhata';
    final bal = party.currentBalancePaise;
    final balStatus = bal > 0
        ? '${l10n.get('youWillGet')}: ${CurrencyFormatter.formatPaise(bal)}'
        : bal < 0
            ? '${l10n.get('youWillGive')}: ${CurrencyFormatter.formatPaise(bal.abs())}'
            : l10n.get('settled');

    final buffer = StringBuffer()
      ..writeln('*$bizName - ${l10n.get('statement')}*')
      ..writeln('${party.name} (${party.phone})')
      ..writeln(balStatus)
      ..writeln('---');

    for (final t in _transactions.take(15)) {
      final dateStr = DateFormat('dd/MM/yy').format(t.timestamp);
      final typeLabel =
          t.type == TransactionType.udhar ? l10n.get('udhar') : l10n.get('jama');
      final amt = CurrencyFormatter.formatPaise(t.amountPaise);
      final note = (t.note != null && t.note!.isNotEmpty) ? ' (${t.note})' : '';
      buffer.writeln('$dateStr | $typeLabel: $amt$note');
    }
    return buffer.toString();
  }

  Future<void> _shareOnWhatsApp(AppLocalizations l10n) async {
    final phone = _party!.phone.replaceAll(RegExp(r'\D'), '');
    final intlPhone = phone.length == 10 ? '91$phone' : phone;
    final text = Uri.encodeComponent(_buildStatementText(l10n));
    final uri = Uri.parse('https://wa.me/$intlPhone?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await Share.share(_buildStatementText(l10n));
    }
  }

  Future<void> _openAddTransaction(TransactionType type) async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          party: _party!,
          initialType: type,
        ),
      ),
    );
    if (added == true) {
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final party = _party!;
    final bal = party.currentBalancePaise;
    final balColor = bal > 0
        ? AppTheme.udharColor
        : bal < 0
            ? AppTheme.jamaColor
            : Colors.grey;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(party.name),
            Text(
              party.phone,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.description_outlined),
            tooltip: l10n.get('statement'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AccountStatementScreen(party: party),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat_outlined),
            tooltip: l10n.get('shareWhatsapp'),
            onPressed: () => _shareOnWhatsApp(l10n),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: l10n.get('shareStatement'),
            onPressed: () => Share.share(_buildStatementText(l10n)),
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    bal > 0
                        ? l10n.get('youWillGet')
                        : bal < 0
                            ? l10n.get('youWillGive')
                            : l10n.get('settled'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    CurrencyFormatter.formatPaise(bal.abs()),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: balColor,
                        ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _transactions.isEmpty
                    ? Center(child: Text(l10n.get('noTransactions')))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _transactions.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final t = _transactions[index];
                          final isUdhar = t.type == TransactionType.udhar;
                          final sourceLabel = t.entrySource == 'invoice_sale'
                              ? l10n.get('invoiceSale')
                              : t.entrySource == 'invoice_payment'
                                  ? l10n.get('invoicePayment')
                                  : l10n.get('manualEntry');
                          return ListTile(
                            onTap: t.invoiceId != null
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => InvoiceDetailScreen(
                                          invoiceId: t.invoiceId!,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 4),
                            leading: CircleAvatar(
                              backgroundColor: (isUdhar
                                      ? AppTheme.udharColor
                                      : AppTheme.jamaColor)
                                  .withOpacity(0.12),
                              child: Icon(
                                isUdhar
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                color: isUdhar
                                    ? AppTheme.udharColor
                                    : AppTheme.jamaColor,
                              ),
                            ),
                            title: Text(
                              '${isUdhar ? l10n.get('udhar') : l10n.get('jama')} • $sourceLabel'
                              '${t.invoiceNumber != null ? ' (${t.invoiceNumber})' : ''}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${DateFormat('dd MMM yyyy').format(t.timestamp)}${t.note != null ? ' • ${t.note}' : ''}',
                            ),
                            trailing: Text(
                              CurrencyFormatter.formatPaise(t.amountPaise),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isUdhar
                                    ? AppTheme.udharColor
                                    : AppTheme.jamaColor,
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.udharColor,
                      ),
                      onPressed: () =>
                          _openAddTransaction(TransactionType.udhar),
                      icon: const Icon(Icons.arrow_upward),
                      label: Text(l10n.get('addUdhar')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.jamaColor,
                      ),
                      onPressed: () =>
                          _openAddTransaction(TransactionType.jama),
                      icon: const Icon(Icons.arrow_downward),
                      label: Text(l10n.get('receiveJama')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
