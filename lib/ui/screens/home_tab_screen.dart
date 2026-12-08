import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/app_provider.dart';
import 'expenses_screen.dart';
import 'reports_screen.dart';

class HomeTabScreen extends StatelessWidget {
  final VoidCallback onOpenCustomers;
  final VoidCallback onOpenSuppliers;
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenStock;

  const HomeTabScreen({
    super.key,
    required this.onOpenCustomers,
    required this.onOpenSuppliers,
    required this.onOpenTransactions,
    required this.onOpenStock,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final receivablePaise = provider.totalReceivablePaise;
    final payablePaise = provider.totalPayablePaise;
    final netPaise = provider.netBalancePaise;
    final netColor =
        netPaise >= 0 ? AppTheme.udharColor : AppTheme.jamaColor;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: l10n.get('youWillGet'),
                        amount: CurrencyFormatter.formatPaise(receivablePaise),
                        color: AppTheme.udharColor,
                        icon: Icons.arrow_downward_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricTile(
                        label: l10n.get('youWillGive'),
                        amount: CurrencyFormatter.formatPaise(payablePaise),
                        color: AppTheme.jamaColor,
                        icon: Icons.arrow_upward_rounded,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.get('netBalance'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    Text(
                      CurrencyFormatter.formatPaise(netPaise, showSign: true),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: netColor,
                          ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _MiniStat(
                      label: l10n.get('todaySales'),
                      value: CurrencyFormatter.formatPaise(
                          provider.todaySalesPaise),
                    ),
                    _MiniStat(
                      label: l10n.get('todayReceived'),
                      value: CurrencyFormatter.formatPaise(
                          provider.todayReceivedPaise),
                    ),
                    _MiniStat(
                      label: l10n.get('outstandingInvoices'),
                      value: CurrencyFormatter.formatPaise(
                          provider.totalOutstandingInvoicesPaise),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          l10n.get('quickActions'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _QuickActionCard(
              icon: Icons.people_outline,
              label: l10n.get('viewCustomers'),
              onTap: onOpenCustomers,
            ),
            _QuickActionCard(
              icon: Icons.local_shipping_outlined,
              label: l10n.get('viewSuppliers'),
              onTap: onOpenSuppliers,
            ),
            _QuickActionCard(
              icon: Icons.receipt_long_outlined,
              label: l10n.get('viewTransactions'),
              onTap: onOpenTransactions,
            ),
            _QuickActionCard(
              icon: Icons.inventory_2_outlined,
              label: l10n.get('viewProducts'),
              onTap: onOpenStock,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReportsScreen()),
                  );
                },
                icon: const Icon(Icons.bar_chart_rounded),
                label: Text(l10n.get('viewReports')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                  );
                },
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: Text(l10n.get('expenses')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final IconData icon;

  const _MetricTile({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: colorScheme.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
