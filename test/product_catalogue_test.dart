import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bizkhata/core/l10n/app_localizations.dart';
import 'package:bizkhata/data/models/product.dart';
import 'package:bizkhata/providers/app_provider.dart';
import 'package:bizkhata/ui/screens/product_catalogue_screen.dart';
import 'package:bizkhata/ui/screens/product_form_screen.dart';

class FakeProductAppProvider extends AppProvider {
  final List<Product> _fakeProducts = [
    Product(
      id: 1,
      name: 'Basmati Rice 5kg',
      sku: 'RICE-001',
      category: 'Grocery',
      unit: 'bag',
      purchasePricePaise: 45000,
      sellingPricePaise: 52000,
    ),
    Product(
      id: 2,
      name: 'Accounting Consultation',
      sku: 'SRV-01',
      category: 'Services',
      unit: 'hour',
      purchasePricePaise: 0,
      sellingPricePaise: 150000,
    ),
    Product(
      id: 3,
      name: 'Old Sugar Pack',
      sku: 'SUG-99',
      category: 'Grocery',
      unit: 'kg',
      purchasePricePaise: 4000,
      sellingPricePaise: 4500,
      isArchived: true,
    ),
  ];

  @override
  List<Product> get products => List.unmodifiable(_fakeProducts);

  @override
  Future<void> initialize() async {}

  @override
  Future<void> addProduct(Product product) async {
    _fakeProducts.add(product.copyWith(id: _fakeProducts.length + 1));
    notifyListeners();
  }

  @override
  Future<void> updateProduct(Product product) async {
    final idx = _fakeProducts.indexWhere((p) => p.id == product.id);
    if (idx != -1) {
      _fakeProducts[idx] = product;
      notifyListeners();
    }
  }

  @override
  Future<void> toggleProductArchived(int id, bool isArchived) async {
    final idx = _fakeProducts.indexWhere((p) => p.id == id);
    if (idx != -1) {
      _fakeProducts[idx] = _fakeProducts[idx].copyWith(isArchived: isArchived);
      notifyListeners();
    }
  }
}

Widget _wrapWithApp(AppProvider provider, Widget child) {
  return ChangeNotifierProvider<AppProvider>.value(
    value: provider,
    child: MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ),
  );
}

void main() {
  test('Product model serializes and deserializes paise accurately', () {
    final product = Product(
      id: 10,
      name: 'Cooking Oil 1L',
      sku: 'OIL-1L',
      category: 'Grocery',
      unit: 'bottle',
      purchasePricePaise: 12550,
      sellingPricePaise: 14500,
      isArchived: false,
    );

    final map = product.toMap();
    expect(map['purchase_price_paise'], 12550);
    expect(map['selling_price_paise'], 14500);
    expect(map['is_archived'], 0);

    final restored = Product.fromMap(map);
    expect(restored.id, 10);
    expect(restored.name, 'Cooking Oil 1L');
    expect(restored.sku, 'OIL-1L');
    expect(restored.purchasePricePaise, 12550);
    expect(restored.sellingPricePaise, 14500);
    expect(restored.isArchived, false);
  });

  testWidgets('ProductCatalogueScreen search, category filter, and archived toggle',
      (WidgetTester tester) async {
    final provider = FakeProductAppProvider();
    await tester.pumpWidget(_wrapWithApp(provider, const ProductCatalogueScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Basmati Rice 5kg'), findsOneWidget);
    expect(find.text('Accounting Consultation'), findsOneWidget);
    expect(find.text('Old Sugar Pack'), findsNothing);

    // Search by SKU
    await tester.enterText(find.byType(TextField), 'SRV-01');
    await tester.pump();
    expect(find.text('Accounting Consultation'), findsOneWidget);
    expect(find.text('Basmati Rice 5kg'), findsNothing);

    // Clear search
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(find.text('Basmati Rice 5kg'), findsOneWidget);

    // Filter by category
    await tester.tap(find.widgetWithText(FilterChip, 'Grocery'));
    await tester.pump();
    expect(find.text('Basmati Rice 5kg'), findsOneWidget);
    expect(find.text('Accounting Consultation'), findsNothing);

    // Reset category and show archived
    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'Show Archived'));
    await tester.pump();
    expect(find.text('Old Sugar Pack'), findsOneWidget);
  });

  testWidgets('ProductFormScreen validates input and adds product',
      (WidgetTester tester) async {
    final provider = FakeProductAppProvider();
    await tester.pumpWidget(_wrapWithApp(provider, const ProductCatalogueScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProductFormScreen), findsOneWidget);

    // Submit empty form -> validation errors
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter product or service name'), findsOneWidget);

    // Fill valid product
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Tea Powder 250g');
    await tester.enterText(fields.at(1), 'TEA-250');
    await tester.enterText(fields.at(2), 'Beverages');
    await tester.enterText(fields.at(3), 'pack');
    await tester.enterText(fields.at(4), '95.50');
    await tester.enterText(fields.at(5), '120');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Tea Powder 250g'), findsOneWidget);
    expect(provider.products.last.purchasePricePaise, 9550);
    expect(provider.products.last.sellingPricePaise, 12000);
  });
}
