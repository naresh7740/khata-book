import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/data/database/database_helper.dart';
import 'package:bizkhata/data/models/invoice.dart';
import 'package:bizkhata/data/models/product.dart';
import 'package:bizkhata/data/models/stock_movement.dart';

void main() {
  test('Product and StockMovement support fractional stock quantities', () {
    final product = Product(
      id: 1,
      name: 'Basmati Rice 5kg',
      category: 'Grocery',
      unit: 'kg',
      purchasePricePaise: 8000,
      sellingPricePaise: 10000,
      openingStock: 50.0,
      currentStock: 48.5,
      lowStockAlert: 10.0,
      trackInventory: true,
    );

    final map = product.toMap();
    expect(map['opening_stock'], 50.0);
    expect(map['current_stock'], 48.5);
    expect(map['track_inventory'], 1);

    final restored = Product.fromMap(map);
    expect(restored.currentStock, 48.5);
    expect(restored.lowStockAlert, 10.0);

    final movement = StockMovement(
      productId: 1,
      movementType: StockMovementType.sale,
      previousQty: 50.0,
      quantityDelta: -1.5,
      remainingQty: 48.5,
      invoiceId: 10,
      invoiceNumber: 'MGS001',
      reason: 'Invoice MGS001',
      createdAt: DateTime(2026, 12, 8),
    );
    final mRestored = StockMovement.fromMap(movement.toMap());
    expect(mRestored.quantityDelta, -1.5);
    expect(mRestored.remainingQty, 48.5);
    expect(mRestored.invoiceNumber, 'MGS001');
  });

  test('InvoiceItem calculates fractional quantities accurately in paise', () {
    final item = InvoiceItem(
      productId: 1,
      productName: 'Basmati Rice',
      unit: 'kg',
      quantity: 1.5,
      unitPricePaise: 10000, // Rs. 100.00
      discountPaise: 500, // Rs. 5.00
    );
    expect(item.lineGrossPaise, 15000);
    expect(item.lineTotalPaise, 14500);
  });

  test('InsufficientStockException formats clear message', () {
    final ex = InsufficientStockException(
      'Basmati Rice 5kg',
      available: 2.0,
      requested: 5.0,
    );
    expect(ex.toString().contains('Basmati Rice 5kg'), true);
    expect(ex.toString().contains('available: 2.0'), true);
    expect(ex.toString().contains('requested: 5.0'), true);
  });
}
