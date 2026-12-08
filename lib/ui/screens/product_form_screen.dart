import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/product.dart';
import '../../providers/app_provider.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _categoryController;
  late final TextEditingController _unitController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _openingStockController;
  late final TextEditingController _lowStockAlertController;
  bool _trackInventory = true;
  bool _isSaving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _categoryController = TextEditingController(text: p?.category ?? '');
    _unitController = TextEditingController(text: p?.unit ?? 'pcs');
    _purchasePriceController = TextEditingController(
      text: p != null ? _paiseToInput(p.purchasePricePaise) : '',
    );
    _sellingPriceController = TextEditingController(
      text: p != null ? _paiseToInput(p.sellingPricePaise) : '',
    );
    _trackInventory = p?.trackInventory ?? true;
    _openingStockController = TextEditingController(
      text: p != null ? p.openingStock.toString() : '0',
    );
    _lowStockAlertController = TextEditingController(
      text: p != null ? p.lowStockAlert.toString() : '0',
    );
  }

  String _paiseToInput(int paise) {
    final rupees = paise ~/ 100;
    final rem = paise % 100;
    if (rem == 0) return rupees.toString();
    return '$rupees.${rem.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _categoryController.dispose();
    _unitController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _openingStockController.dispose();
    _lowStockAlertController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final l10n = AppLocalizations.of(context);
    final provider = context.read<AppProvider>();

    final purchasePaise =
        CurrencyFormatter.parseRupeesToPaise(_purchasePriceController.text) ?? 0;
    final sellingPaise =
        CurrencyFormatter.parseRupeesToPaise(_sellingPriceController.text) ?? 0;
    final skuText = _skuController.text.trim();
    final openingStock =
        double.tryParse(_openingStockController.text.trim()) ?? 0.0;
    final lowStockAlert =
        double.tryParse(_lowStockAlertController.text.trim()) ?? 0.0;

    try {
      if (_isEditing) {
        final updated = widget.product!.copyWith(
          name: _nameController.text.trim(),
          sku: skuText.isEmpty ? null : skuText,
          clearSku: skuText.isEmpty,
          category: _categoryController.text.trim(),
          unit: _unitController.text.trim(),
          purchasePricePaise: purchasePaise,
          sellingPricePaise: sellingPaise,
          openingStock: openingStock,
          lowStockAlert: lowStockAlert,
          trackInventory: _trackInventory,
          updatedAt: DateTime.now(),
        );
        await provider.updateProduct(updated);
      } else {
        final product = Product(
          name: _nameController.text.trim(),
          sku: skuText.isEmpty ? null : skuText,
          category: _categoryController.text.trim(),
          unit: _unitController.text.trim(),
          purchasePricePaise: purchasePaise,
          sellingPricePaise: sellingPaise,
          openingStock: _trackInventory ? openingStock : 0.0,
          currentStock: _trackInventory ? openingStock : 0.0,
          lowStockAlert: _trackInventory ? lowStockAlert : 0.0,
          trackInventory: _trackInventory,
        );
        await provider.addProduct(product);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.get('productSaved'))),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.get('editProduct') : l10n.get('addProduct')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.get('productName'),
                prefixIcon: const Icon(Icons.inventory_2_outlined),
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? l10n.get('enterProductName')
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _skuController,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: l10n.get('sku'),
                prefixIcon: const Icon(Icons.qr_code_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _categoryController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l10n.get('category'),
                      prefixIcon: const Icon(Icons.category_outlined),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? l10n.get('enterCategory')
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    decoration: InputDecoration(
                      labelText: l10n.get('unit'),
                      prefixIcon: const Icon(Icons.straighten_outlined),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? l10n.get('enterUnit')
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _purchasePriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('purchasePrice'),
                      prefixIcon: const Icon(Icons.currency_rupee),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return l10n.get('invalidPrice');
                      }
                      final paise = CurrencyFormatter.parseRupeesToPaise(val);
                      if (paise == null || paise < 0) {
                        return l10n.get('invalidPrice');
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _sellingPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.get('sellingPrice'),
                      prefixIcon: const Icon(Icons.currency_rupee),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return l10n.get('invalidPrice');
                      }
                      final paise = CurrencyFormatter.parseRupeesToPaise(val);
                      if (paise == null || paise < 0) {
                        return l10n.get('invalidPrice');
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.get('trackInventory')),
              value: _trackInventory,
              onChanged: (v) => setState(() => _trackInventory = v),
            ),
            if (_trackInventory) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _openingStockController,
                      enabled: !_isEditing,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: l10n.get('openingStock'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lowStockAlertController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: l10n.get('lowStockAlert'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(l10n.get('save')),
            ),
          ],
        ),
      ),
    );
  }
}
