import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/report_exporter.dart';
import '../../core/utils/sms_helper.dart';
import '../../core/utils/statement_calculator.dart';
import '../../data/models/khata_transaction.dart';
import '../../data/models/party.dart';
import '../../providers/app_provider.dart';
import 'invoice_detail_screen.dart';

class AccountStatementScreen extends StatefulWidget {
  final Party party;

  const AccountStatementScreen({super.key, required this.party});

  @override
  State<AccountStatementScreen> createState() => _AccountStatementScreenState();
}

class _AccountStatementScreenState extends State<AccountStatementScreen> {
  StatementDatePreset _preset = StatementDatePreset.allTime;
  DateTimeRange? _customRange;
  StatementTxnFilter _filter = StatementTxnFilter.all;
  String _searchQuery = '';
  bool _newestFirst = true;
  List<KhataTransaction> _allTxns = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTxns();
  }

  Future<void> _loadTxns() async {
    final txns = await context
        .read<AppProvider>()
        .getPartyTransactions(widget.party.id!);
    if (mounted) {
      setState(() {
        _allTxns = txns;
        _loading = false;
      });
    }
  }

  DateTimeRange get _activeRange => StatementCalculator.resolveDateRange(
        _preset,
        customRange: _customRange,
      );

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _activeRange,
    );
    if (picked != null) {
      setState(() {
        _customRange = picked;
        _preset = StatementDatePreset.custom;
      });
    }
  }

  Future<void> _exportPdf(AccountStatement statement) async {
    final provider = context.read<AppProvider>();
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final bytes = await ReportExporter.buildStatementPdf(
      statement: statement,
      businessName: bizName,
      businessPhone: provider.businessProfile?.phone,
      businessAddress: provider.businessProfile?.address,
    );
    await Printing.layoutPdf(
      name: 'Statement_${widget.party.name}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _exportCsv(AccountStatement statement) async {
    final provider = context.read<AppProvider>();
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final csv = ReportExporter.buildStatementCsv(
      statement: statement,
      businessName: bizName,
    );
    final file = await ReportExporter.saveTextFile(
      content: csv,
      fileName: 'statement_${widget.party.id}.csv',
    );
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Account Statement - ${widget.party.name}',
    );
  }

  Future<void> _sendReminder(AccountStatement statement) async {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final msg = SmsHelper.buildPaymentReminderMessage(
      customerName: widget.party.name,
      businessName: bizName,
      outstandingPaise: statement.currentBalancePaise,
      languageCode: provider.billingSettings.defaultSmsLanguage,
    );
    final ctrl = TextEditingController(text: msg);
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('sendReminder')),
        content: TextField(
          controller: ctrl,
          maxLines: 7,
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
            label: Text(l10n.get('sendReminder')),
          ),
        ],
      ),
    );
    if (send == true && mounted) {
      final res = await SmsHelper.openSmsComposer(
        rawPhone: widget.party.phone,
        message: ctrl.text,
      );
      if (!mounted) return;
      if (!res.launched && res.errorKey != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.get(res.errorKey!))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final statement = StatementCalculator.computeStatement(
      party: widget.party,
      partyTransactions: _allTxns,
      range: _activeRange,
    );
    final displayed = statement.filterEntries(
      searchQuery: _searchQuery,
      filter: _filter,
      newestFirst: _newestFirst,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.get('statement')} • ${widget.party.name}'),
        actions: [
          IconButton(
            icon: Icon(_newestFirst ? Icons.arrow_downward : Icons.arrow_upward),
            tooltip: l10n.get('sortOrder'),
            onPressed: () => setState(() => _newestFirst = !_newestFirst),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'pdf') _exportPdf(statement);
              if (v == 'csv') _exportCsv(statement);
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'pdf', child: Text(l10n.get('exportPdf'))),
              PopupMenuItem(value: 'csv', child: Text(l10n.get('exportCsv'))),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSummaryCard(context, l10n, statement),
                _buildDateBar(l10n),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: l10n.get('search'),
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      _filterChip(l10n.get('all'), StatementTxnFilter.all),
                      _filterChip(l10n.get('udhar'), StatementTxnFilter.udhar),
                      _filterChip(l10n.get('jama'), StatementTxnFilter.jama),
                      _filterChip(
                          l10n.get('invoiceSale'), StatementTxnFilter.invoice),
                      _filterChip(
                          l10n.get('manualEntry'), StatementTxnFilter.manual),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: displayed.isEmpty
                      ? Center(child: Text(l10n.get('noTransactions')))
                      : ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: displayed.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final entry = displayed[idx];
                            final t = entry.transaction;
                            final isUdhar = t.type == TransactionType.udhar;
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
                              title: Text(
                                '${isUdhar ? l10n.get('udhar') : l10n.get('jama')}'
                                '${t.invoiceNumber != null ? ' • ${t.invoiceNumber}' : ''}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                '${DateFormat('dd MMM yyyy').format(t.timestamp)}'
                                '${t.note != null && t.note!.isNotEmpty ? ' • ${t.note}' : ''}',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyFormatter.formatPaise(
                                        t.amountPaise),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isUdhar
                                          ? AppTheme.udharColor
                                          : AppTheme.jamaColor,
                                    ),
                                  ),
                                  Text(
                                    '${l10n.get('balance')}: ${CurrencyFormatter.formatPaise(entry.runningBalancePaise)}',
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: widget.party.type == PartyType.customer &&
              statement.currentBalancePaise > 0
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () => _sendReminder(statement),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(l10n.get('sendReminder')),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    AppLocalizations l10n,
    AccountStatement s,
  ) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SumCol(
                  l10n.get('openingBalance'),
                  CurrencyFormatter.formatPaise(s.openingBalancePaise),
                ),
                _SumCol(
                  l10n.get('udhar'),
                  CurrencyFormatter.formatPaise(s.totalUdharPaise),
                  color: AppTheme.udharColor,
                ),
                _SumCol(
                  l10n.get('jama'),
                  CurrencyFormatter.formatPaise(s.totalJamaPaise),
                  color: AppTheme.jamaColor,
                ),
                _SumCol(
                  l10n.get('closingBalance'),
                  CurrencyFormatter.formatPaise(s.closingBalancePaise),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateBar(AppLocalizations l10n) {
    final items = {
      StatementDatePreset.allTime: l10n.get('allTime'),
      StatementDatePreset.today: l10n.get('today'),
      StatementDatePreset.thisWeek: l10n.get('thisWeek'),
      StatementDatePreset.thisMonth: l10n.get('thisMonth'),
      StatementDatePreset.lastMonth: l10n.get('lastMonth'),
      StatementDatePreset.thisFinancialYear: l10n.get('thisFinancialYear'),
      StatementDatePreset.custom: l10n.get('custom'),
    };
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: items.entries.map((e) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(e.value),
              selected: _preset == e.key,
              onSelected: (_) {
                if (e.key == StatementDatePreset.custom) {
                  _pickCustomRange();
                } else {
                  setState(() => _preset = e.key);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _filterChip(String label, StatementTxnFilter f) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _filter == f,
        onSelected: (_) => setState(() => _filter = f),
      ),
    );
  }
}

class _SumCol extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _SumCol(this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
      ],
    );
  }
}
