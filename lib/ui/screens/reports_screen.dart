import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/report_calculator.dart';
import '../../core/utils/report_exporter.dart';
import '../../data/models/invoice.dart';
import '../../data/models/invoice_payment.dart';
import '../../data/models/stock_movement.dart';
import '../../providers/app_provider.dart';
import 'invoice_detail_screen.dart';
import 'party_detail_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportDatePreset _preset = ReportDatePreset.thisMonth;
  DateTimeRange? _customRange;
  String _outstandingSearch = '';
  List<InvoicePayment> _payments = [];
  List<StockMovement> _movements = [];
  bool _loadingExtra = true;

  @override
  void initState() {
    super.initState();
    _loadExtra();
  }

  Future<void> _loadExtra() async {
    final provider = context.read<AppProvider>();
    final payments = await provider.getAllInvoicePayments();
    final movements = await provider.getAllStockMovements();
    if (mounted) {
      setState(() {
        _payments = payments;
        _movements = movements;
        _loadingExtra = false;
      });
    }
  }

  DateTimeRange get _activeRange => ReportCalculator.resolveDateRange(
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
        _preset = ReportDatePreset.custom;
      });
    }
  }

  Future<void> _exportSalesPdf(
    AppProvider provider,
    SalesReportSummary sales,
  ) async {
    final bizName = provider.businessProfile?.businessName ?? 'BizKhata';
    final range = _activeRange;
    final finalized = provider.invoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            !i.invoiceDate.isBefore(range.start) &&
            !i.invoiceDate.isAfter(range.end))
        .toList();

    final bytes = await ReportExporter.buildPdfReport(
      businessName: bizName,
      reportTitle: 'Sales Report',
      range: range,
      headers: ['Bill No', 'Date', 'Customer', 'Total', 'Paid', 'Due'],
      rows: finalized
          .map((i) => [
                i.invoiceNumber,
                DateFormat('dd/MM/yyyy').format(i.invoiceDate),
                i.customerName,
                ReportExporter.formatPdfRs(i.totalPaise),
                ReportExporter.formatPdfRs(i.paidPaise),
                ReportExporter.formatPdfRs(i.balanceDuePaise),
              ])
          .toList(),
      totalsRow: [
        'TOTAL',
        '${sales.invoiceCount} bills',
        '',
        ReportExporter.formatPdfRs(sales.netSalesPaise),
        '',
        '',
      ],
    );
    await Printing.layoutPdf(
      name: 'BizKhata_Sales_Report.pdf',
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _exportSalesCsv(AppProvider provider) async {
    final range = _activeRange;
    final finalized = provider.invoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            !i.invoiceDate.isBefore(range.start) &&
            !i.invoiceDate.isAfter(range.end))
        .toList();

    final csv = ReportExporter.buildCsv(
      headers: ['Bill No', 'Date', 'Customer', 'Total', 'Paid', 'Balance Due'],
      rows: finalized
          .map((i) => [
                i.invoiceNumber,
                DateFormat('yyyy-MM-dd').format(i.invoiceDate),
                i.customerName,
                (i.totalPaise / 100).toStringAsFixed(2),
                (i.paidPaise / 100).toStringAsFixed(2),
                (i.balanceDuePaise / 100).toStringAsFixed(2),
              ])
          .toList(),
    );
    final file = await ReportExporter.saveTextFile(
      content: csv,
      fileName: 'bizkhata_sales_report.csv',
    );
    await Share.shareXFiles([XFile(file.path)], subject: 'BizKhata Sales CSV');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final range = _activeRange;
    final sales = ReportCalculator.computeSalesReport(provider.invoices, range);
    final collections = ReportCalculator.computeCollectionReport(
      invoicePayments: _payments,
      transactions: provider.allTransactions,
      range: range,
    );
    final productRows = ReportCalculator.computeProductSalesReport(
      allInvoices: provider.invoices,
      products: provider.products,
      range: range,
    );
    final customerRows = ReportCalculator.computeCustomerReport(
      customers: provider.customers,
      allInvoices: provider.invoices,
      transactions: provider.allTransactions,
      range: range,
    );
    final stockRows = ReportCalculator.computeStockReport(
      products: provider.products,
      movements: _movements,
    );

    final grossProfitKnown = productRows.every((r) => r.hasCompleteCost);
    final totalGrossProfitPaise = productRows.fold<int>(
        0, (sum, r) => sum + (r.grossProfitPaise ?? 0));

    final pl = ReportCalculator.computeProfitLoss(
      allInvoices: provider.invoices,
      expenses: provider.expenses,
      range: range,
    );

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.get('reports')),
          actions: [
            PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'pdf') _exportSalesPdf(provider, sales);
                if (val == 'csv') _exportSalesCsv(provider);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'pdf',
                  child: Text(l10n.get('exportPdf')),
                ),
                PopupMenuItem(
                  value: 'csv',
                  child: Text(l10n.get('exportCsv')),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l10n.get('overview')),
              Tab(text: l10n.get('sales')),
              Tab(text: l10n.get('collections')),
              Tab(text: l10n.get('outstanding')),
              Tab(text: l10n.get('productsAndStock')),
              Tab(text: l10n.get('profitLoss')),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildDateFilterBar(l10n, range),
            if (_loadingExtra) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: TabBarView(
                children: [
                  _buildOverviewTab(
                    context,
                    l10n,
                    provider,
                    sales,
                    collections,
                    grossProfitKnown,
                    totalGrossProfitPaise,
                  ),
                  _buildSalesTab(context, l10n, provider, sales, range),
                  _buildCollectionsTab(context, l10n, collections),
                  _buildOutstandingTab(context, l10n, provider),
                  _buildProductsAndStockTab(
                    context,
                    l10n,
                    productRows,
                    customerRows,
                    stockRows,
                  ),
                  _buildProfitLossTab(context, l10n, pl),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateFilterBar(AppLocalizations l10n, DateTimeRange range) {
    final labels = {
      ReportDatePreset.today: l10n.get('today'),
      ReportDatePreset.yesterday: l10n.get('yesterday'),
      ReportDatePreset.thisWeek: l10n.get('thisWeek'),
      ReportDatePreset.thisMonth: l10n.get('thisMonth'),
      ReportDatePreset.lastMonth: l10n.get('lastMonth'),
      ReportDatePreset.thisFinancialYear: l10n.get('thisFinancialYear'),
      ReportDatePreset.lastFinancialYear: l10n.get('lastFinancialYear'),
      ReportDatePreset.custom:
          '${DateFormat('dd/MM').format(range.start)}-${DateFormat('dd/MM').format(range.end)}',
    };

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: labels.entries.map((e) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(e.value),
              selected: _preset == e.key,
              onSelected: (_) {
                if (e.key == ReportDatePreset.custom) {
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

  Widget _buildOverviewTab(
    BuildContext context,
    AppLocalizations l10n,
    AppProvider provider,
    SalesReportSummary sales,
    CollectionReportSummary collections,
    bool grossProfitKnown,
    int totalGrossProfitPaise,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.75,
          children: [
            _StatCard(
              title: l10n.get('totalSales'),
              value: CurrencyFormatter.formatPaise(sales.netSalesPaise),
              color: Theme.of(context).colorScheme.primary,
            ),
            _StatCard(
              title: l10n.get('totalCollection'),
              value: CurrencyFormatter.formatPaise(collections.totalCollectionPaise),
              color: AppTheme.jamaColor,
            ),
            _StatCard(
              title: l10n.get('outstandingInvoices'),
              value: CurrencyFormatter.formatPaise(
                  provider.totalOutstandingInvoicesPaise),
              color: AppTheme.udharColor,
            ),
            _StatCard(
              title: l10n.get('totalDiscounts'),
              value: CurrencyFormatter.formatPaise(sales.totalDiscountPaise),
            ),
            _StatCard(
              title: l10n.get('youWillGet'),
              value: CurrencyFormatter.formatPaise(provider.totalReceivablePaise),
              color: AppTheme.udharColor,
            ),
            _StatCard(
              title: l10n.get('youWillGive'),
              value: CurrencyFormatter.formatPaise(provider.totalPayablePaise),
              color: AppTheme.jamaColor,
            ),
            _StatCard(
              title: l10n.get('grossProfit'),
              value: grossProfitKnown
                  ? CurrencyFormatter.formatPaise(totalGrossProfitPaise)
                  : l10n.get('costUnavailable'),
            ),
            _StatCard(
              title: l10n.get('totalInvoices'),
              value: sales.invoiceCount.toString(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (sales.dailySalesPaise.isNotEmpty) ...[
          Text(
            l10n.get('dailySalesTrend'),
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _DailyBarChart(dailySalesPaise: sales.dailySalesPaise),
        ],
      ],
    );
  }

  Widget _buildSalesTab(
    BuildContext context,
    AppLocalizations l10n,
    AppProvider provider,
    SalesReportSummary sales,
    DateTimeRange range,
  ) {
    final finalized = provider.invoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            !i.invoiceDate.isBefore(range.start) &&
            !i.invoiceDate.isAfter(range.end))
        .toList();

    if (finalized.isEmpty) {
      return Center(child: Text(l10n.get('noInvoices')));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _KvRow(l10n.get('totalInvoices'), '${sales.invoiceCount}'),
                _KvRow(l10n.get('paid'), '${sales.paidCount}'),
                _KvRow(l10n.get('partial'), '${sales.partialCount}'),
                _KvRow(l10n.get('unpaid'), '${sales.unpaidCount}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...finalized.map((inv) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InvoiceDetailScreen(invoiceId: inv.id!),
                    ),
                  );
                },
                title: Text('${inv.invoiceNumber} • ${inv.customerName}'),
                subtitle: Text(DateFormat('dd MMM yyyy').format(inv.invoiceDate)),
                trailing: Text(
                  CurrencyFormatter.formatPaise(inv.totalPaise),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildCollectionsTab(
    BuildContext context,
    AppLocalizations l10n,
    CollectionReportSummary collections,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _KvRow(
                  l10n.get('totalCollection'),
                  CurrencyFormatter.formatPaise(
                      collections.totalCollectionPaise),
                  bold: true,
                ),
                const Divider(),
                ...PaymentMethod.values.map((m) => _KvRow(
                      l10n.get(m.name),
                      CurrencyFormatter.formatPaise(
                          collections.byMethodPaise[m] ?? 0),
                    )),
                const Divider(),
                _KvRow(
                  l10n.get('invoicePayment'),
                  CurrencyFormatter.formatPaise(
                      collections.invoicePaymentsPaise),
                ),
                _KvRow(
                  l10n.get('manualEntry'),
                  CurrencyFormatter.formatPaise(
                      collections.manualPaymentsPaise),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOutstandingTab(
    BuildContext context,
    AppLocalizations l10n,
    AppProvider provider,
  ) {
    final q = _outstandingSearch.trim().toLowerCase();
    final pending = provider.invoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            i.balanceDuePaise > 0 &&
            (q.isEmpty ||
                i.customerName.toLowerCase().contains(q) ||
                i.invoiceNumber.toLowerCase().contains(q)))
        .toList()
      ..sort((a, b) => b.balanceDuePaise.compareTo(a.balanceDuePaise));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              hintText: l10n.get('searchInvoices'),
              prefixIcon: const Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _outstandingSearch = v),
          ),
        ),
        Expanded(
          child: pending.isEmpty
              ? Center(child: Text(l10n.get('noInvoices')))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: pending.length,
                  itemBuilder: (context, idx) {
                    final inv = pending[idx];
                    final days =
                        DateTime.now().difference(inv.invoiceDate).inDays;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  InvoiceDetailScreen(invoiceId: inv.id!),
                            ),
                          );
                        },
                        title:
                            Text('${inv.invoiceNumber} • ${inv.customerName}'),
                        subtitle: Text(
                          '${DateFormat('dd MMM yyyy').format(inv.invoiceDate)} • $days d',
                        ),
                        trailing: Text(
                          CurrencyFormatter.formatPaise(inv.balanceDuePaise),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.udharColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildProductsAndStockTab(
    BuildContext context,
    AppLocalizations l10n,
    List<ProductSalesRow> productRows,
    List<CustomerReportRow> customerRows,
    List<StockReportRow> stockRows,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.get('productSales'),
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (productRows.isEmpty)
          Text(l10n.get('noProducts'))
        else
          ...productRows.map((r) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  title: Text(r.productName),
                  subtitle: Text(
                    '${r.qtySold.toStringAsFixed(r.qtySold == r.qtySold.roundToDouble() ? 0 : 2)} ${r.unit}'
                    '${r.hasCompleteCost ? ' • ${l10n.get('grossProfit')}: ${CurrencyFormatter.formatPaise(r.grossProfitPaise!)}' : ' • ${l10n.get('costUnavailable')}'}',
                  ),
                  trailing: Text(
                    CurrencyFormatter.formatPaise(r.netSalesPaise),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              )),
        const SizedBox(height: 16),
        Text(
          l10n.get('customerSummary'),
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...customerRows.take(20).map((c) => Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PartyDetailScreen(party: c.customer),
                    ),
                  );
                },
                title: Text(c.customer.name),
                subtitle: Text(
                  '${l10n.get('totalInvoices')}: ${c.invoiceCount} • ${l10n.get('outstandingInvoices')}: ${CurrencyFormatter.formatPaise(c.invoiceOutstandingPaise)}',
                ),
                trailing: Text(
                  CurrencyFormatter.formatPaise(c.invoiceSalesPaise),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildProfitLossTab(
    BuildContext context,
    AppLocalizations l10n,
    ProfitLossSummary pl,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _KvRow(
                  l10n.get('totalSales'),
                  CurrencyFormatter.formatPaise(pl.netSalesPaise),
                ),
                _KvRow(
                  l10n.get('totalDiscounts'),
                  CurrencyFormatter.formatPaise(pl.salesDiscountsPaise),
                ),
                _KvRow(
                  'COGS',
                  pl.cogsPaise != null
                      ? CurrencyFormatter.formatPaise(pl.cogsPaise!)
                      : l10n.get('costUnavailable'),
                ),
                const Divider(),
                _KvRow(
                  l10n.get('grossProfit'),
                  pl.grossProfitPaise != null
                      ? CurrencyFormatter.formatPaise(pl.grossProfitPaise!)
                      : l10n.get('costUnavailable'),
                  bold: true,
                ),
                _KvRow(
                  l10n.get('operatingExpenses'),
                  CurrencyFormatter.formatPaise(pl.operatingExpensesPaise),
                ),
                const Divider(),
                _KvRow(
                  l10n.get('estimatedNetProfit'),
                  pl.estimatedNetProfitPaise != null
                      ? '${CurrencyFormatter.formatPaise(pl.estimatedNetProfitPaise!, showSign: true)}'
                          '${pl.netMarginPercent != null ? ' (${pl.netMarginPercent!.toStringAsFixed(2)}%)' : ''}'
                      : l10n.get('costUnavailable'),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color? color;

  const _StatCard({required this.title, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KvRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _KvRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyBarChart extends StatelessWidget {
  final Map<DateTime, int> dailySalesPaise;

  const _DailyBarChart({required this.dailySalesPaise});

  @override
  Widget build(BuildContext context) {
    final entries = dailySalesPaise.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final recent = entries.length > 7
        ? entries.sublist(entries.length - 7)
        : entries;
    final maxVal = recent.fold<int>(1, (m, e) => e.value > m ? e.value : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: recent.map((e) {
              final ratio = e.value / maxVal;
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 20,
                    height: (90 * ratio).clamp(6.0, 90.0),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('dd/MM').format(e.key),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
