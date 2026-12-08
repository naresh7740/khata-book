import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/invoice.dart';
import '../../providers/app_provider.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

enum _DateFilter { all, today, last7Days, thisMonth }

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _DateFilter _dateFilter = _DateFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Invoice> _filterInvoices(List<Invoice> invoices) {
    final query = _searchQuery.trim().toLowerCase();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    return invoices.where((inv) {
      if (query.isNotEmpty) {
        final numMatch = inv.invoiceNumber.toLowerCase().contains(query);
        final custMatch = inv.customerName.toLowerCase().contains(query);
        if (!numMatch && !custMatch) return false;
      }

      switch (_dateFilter) {
        case _DateFilter.all:
          return true;
        case _DateFilter.today:
          return !inv.invoiceDate.isBefore(todayStart);
        case _DateFilter.last7Days:
          final sevenDaysAgo = todayStart.subtract(const Duration(days: 6));
          return !inv.invoiceDate.isBefore(sevenDaysAgo);
        case _DateFilter.thisMonth:
          return inv.invoiceDate.year == now.year &&
              inv.invoiceDate.month == now.month;
      }
    }).toList();
  }

  Color _paymentColor(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.paid:
        return AppTheme.jamaColor;
      case PaymentStatus.partial:
        return Colors.orange.shade700;
      case PaymentStatus.unpaid:
        return AppTheme.udharColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final invoices = _filterInvoices(context.watch<AppProvider>().invoices);

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.get('searchInvoices'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildFilterChip(l10n.get('all'), _DateFilter.all),
                const SizedBox(width: 8),
                _buildFilterChip(l10n.get('today'), _DateFilter.today),
                const SizedBox(width: 8),
                _buildFilterChip(l10n.get('last7Days'), _DateFilter.last7Days),
                const SizedBox(width: 8),
                _buildFilterChip(l10n.get('thisMonth'), _DateFilter.thisMonth),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: invoices.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_outlined,
                            size: 56,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.get('noInvoices'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.get('addFirstInvoice'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: invoices.length,
                    itemBuilder: (context, index) {
                      final inv = invoices[index];
                      final payStatus = inv.paymentStatus;
                      final payColor = _paymentColor(payStatus);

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
                          title: Row(
                            children: [
                              Text(
                                inv.invoiceNumber,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  l10n.get(inv.status.name),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${inv.customerName} • ${DateFormat('dd MMM yyyy').format(inv.invoiceDate)}',
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.formatPaise(inv.totalPaise),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                l10n.get(payStatus.name),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: payColor,
                                      fontWeight: FontWeight.w600,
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
            MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: Text(l10n.get('createInvoice')),
      ),
    );
  }

  Widget _buildFilterChip(String label, _DateFilter filter) {
    return FilterChip(
      label: Text(label),
      selected: _dateFilter == filter,
      onSelected: (_) => setState(() => _dateFilter = filter),
    );
  }
}
