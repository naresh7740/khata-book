import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/database/database_helper.dart';
import '../../data/models/product.dart';
import '../../data/models/stock_movement.dart';
import '../../providers/app_provider.dart';
import 'product_form_screen.dart';

class ProductCatalogueScreen extends StatefulWidget {
  const ProductCatalogueScreen({super.key});

  @override
  State<ProductCatalogueScreen> createState() => _ProductCatalogueScreenState();
}

class _ProductCatalogueScreenState extends State<ProductCatalogueScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory;
  bool _showArchived = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _extractCategories(List<Product> products) {
    final set = <String>{};
    for (final p in products) {
      if (_showArchived || !p.isArchived) {
        set.add(p.category);
      }
    }
    final list = set.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  List<Product> _filterProducts(List<Product> products) {
    final query = _searchQuery.trim().toLowerCase();
    return products.where((p) {
      if (!_showArchived && p.isArchived) return false;
      if (_selectedCategory != null && p.category != _selectedCategory) {
        return false;
      }
      if (query.isNotEmpty) {
        final nameMatch = p.name.toLowerCase().contains(query);
        final skuMatch = (p.sku ?? '').toLowerCase().contains(query);
        return nameMatch || skuMatch;
      }
      return true;
    }).toList();
  }

  void _openForm([Product? product]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
  }

  String _formatQty(double qty) {
    if (qty == qty.roundToDouble()) return qty.toInt().toString();
    return qty.toStringAsFixed(2);
  }

  Future<void> _showStockAdjustDialog(
    Product product,
    StockMovementType type,
  ) async {
    final l10n = AppLocalizations.of(context);
    final qtyCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          type == StockMovementType.stockIn
              ? l10n.get('addStock')
              : l10n.get('adjustStock'),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${product.name} (${_formatQty(product.currentStock)} ${product.unit})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: '${l10n.get('quantity')} (${product.unit})',
                  hintText: type == StockMovementType.stockIn ? '10' : '-5 or +5',
                ),
                validator: (v) {
                  final val = double.tryParse((v ?? '').trim());
                  if (val == null || val == 0) return l10n.get('invalidPrice');
                  if (type == StockMovementType.stockIn && val < 0) {
                    return '> 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                  labelText: l10n.get('reasonOptional'),
                ),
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
    );

    if (confirmed == true && mounted) {
      final delta = double.parse(qtyCtrl.text.trim());
      try {
        await context.read<AppProvider>().adjustProductStock(
              productId: product.id!,
              movementType: type,
              quantityDelta: delta,
              reason: reasonCtrl.text.trim().isEmpty
                  ? null
                  : reasonCtrl.text.trim(),
            );
      } on InsufficientStockException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _showStockHistory(Product product) async {
    final l10n = AppLocalizations.of(context);
    final movements =
        await context.read<AppProvider>().getStockMovements(product.id!);
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.get('stockHistory')} — ${product.name}',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (movements.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text(l10n.get('noTransactions'))),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: movements.length,
                    itemBuilder: (_, i) {
                      final m = movements[i];
                      final isPos = m.quantityDelta >= 0;
                      return ListTile(
                        dense: true,
                        title: Text(
                          '${m.movementType.name.toUpperCase()} (${isPos ? '+' : ''}${_formatQty(m.quantityDelta)} ${product.unit})',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isPos
                                ? AppTheme.jamaColor
                                : AppTheme.udharColor,
                          ),
                        ),
                        subtitle: Text(
                          '${DateFormat('dd MMM yyyy, hh:mm a').format(m.createdAt)}'
                          '${m.reason != null ? ' • ${m.reason}' : ''}',
                        ),
                        trailing: Text(
                          '${_formatQty(m.remainingQty)} ${product.unit}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showProductDetails(Product product) {
    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    if (product.isArchived)
                      Chip(
                        label: Text(l10n.get('archived')),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  label: l10n.get('category'),
                  value: product.category,
                ),
                _DetailRow(
                  label: l10n.get('unit'),
                  value: product.unit,
                ),
                if (product.sku != null && product.sku!.isNotEmpty)
                  _DetailRow(
                    label: l10n.get('sku'),
                    value: product.sku!,
                  ),
                _DetailRow(
                  label: l10n.get('purchasePrice'),
                  value: CurrencyFormatter.formatPaise(product.purchasePricePaise),
                ),
                _DetailRow(
                  label: l10n.get('sellingPrice'),
                  value: CurrencyFormatter.formatPaise(product.sellingPricePaise),
                ),
                if (product.trackInventory)
                  _DetailRow(
                    label: l10n.get('currentStock'),
                    value: '${_formatQty(product.currentStock)} ${product.unit}',
                  ),
                const SizedBox(height: 12),
                if (product.trackInventory) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _showStockAdjustDialog(
                                product, StockMovementType.stockIn);
                          },
                          icon: const Icon(Icons.add_box_outlined, size: 18),
                          label: Text(l10n.get('addStock')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _showStockAdjustDialog(
                                product, StockMovementType.adjustment);
                          },
                          icon: const Icon(Icons.tune, size: 18),
                          label: Text(l10n.get('adjustStock')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _showStockHistory(product);
                      },
                      icon: const Icon(Icons.history, size: 18),
                      label: Text(l10n.get('stockHistory')),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await provider.toggleProductArchived(
                            product.id!,
                            !product.isArchived,
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                product.isArchived
                                    ? l10n.get('productUnarchived')
                                    : l10n.get('productArchived'),
                              ),
                            ),
                          );
                        },
                        icon: Icon(
                          product.isArchived
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                        ),
                        label: Text(
                          product.isArchived
                              ? l10n.get('unarchive')
                              : l10n.get('archive'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _openForm(product);
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.get('editProduct')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final allProducts = provider.products;
    final categories = _extractCategories(allProducts);
    if (_selectedCategory != null && !categories.contains(_selectedCategory)) {
      _selectedCategory = null;
    }
    final filtered = _filterProducts(allProducts);

    final activeProducts = allProducts.where((p) => !p.isArchived).toList();
    final lowStockCount = activeProducts
        .where((p) =>
            p.trackInventory &&
            p.currentStock > 0 &&
            p.lowStockAlert > 0 &&
            p.currentStock <= p.lowStockAlert)
        .length;
    final outOfStockCount = activeProducts
        .where((p) => p.trackInventory && p.currentStock <= 0)
        .length;
    final stockValuePaise = activeProducts
        .where((p) => p.trackInventory && p.currentStock > 0)
        .fold<int>(
            0,
            (sum, p) =>
                sum + (p.currentStock * p.purchasePricePaise).round());

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StockStat(
                      label: l10n.get('totalProducts'),
                      value: activeProducts.length.toString(),
                    ),
                    _StockStat(
                      label: l10n.get('lowStock'),
                      value: lowStockCount.toString(),
                      color: Colors.orange.shade700,
                    ),
                    _StockStat(
                      label: l10n.get('outOfStock'),
                      value: outOfStockCount.toString(),
                      color: AppTheme.udharColor,
                    ),
                    _StockStat(
                      label: l10n.get('stockValue'),
                      value: CurrencyFormatter.formatPaise(stockValuePaise),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.get('searchProducts'),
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
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: Text(l10n.get('all')),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                ...categories.map((cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: _selectedCategory == cat,
                        onSelected: (_) => setState(() {
                          _selectedCategory =
                              _selectedCategory == cat ? null : cat;
                        }),
                      ),
                    )),
                FilterChip(
                  label: Text(l10n.get('showArchived')),
                  selected: _showArchived,
                  onSelected: (val) => setState(() => _showArchived = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 56,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.get('noProducts'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.get('addFirstProduct'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final p = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => _showProductDetails(p),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (p.isArchived)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    l10n.get('archived'),
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              [
                                p.category,
                                if (p.trackInventory)
                                  '${_formatQty(p.currentStock)} ${p.unit}'
                                else
                                  p.unit,
                                if (p.sku != null && p.sku!.isNotEmpty)
                                  'SKU: ${p.sku}',
                              ].join(' • '),
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.formatPaise(
                                    p.sellingPricePaise),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                CurrencyFormatter.formatPaise(
                                    p.purchasePricePaise),
                                style: Theme.of(context).textTheme.bodySmall,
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
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(l10n.get('addProduct')),
      ),
    );
  }
}

class _StockStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _StockStat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
