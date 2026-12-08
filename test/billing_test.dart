import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bizkhata/core/l10n/app_localizations.dart';
import 'package:bizkhata/data/models/invoice.dart';
import 'package:bizkhata/data/models/party.dart';
import 'package:bizkhata/data/models/product.dart';
import 'package:bizkhata/providers/app_provider.dart';
import 'package:bizkhata/ui/screens/bills_screen.dart';
import 'package:bizkhata/ui/screens/invoice_form_screen.dart';

class FakeBillingAppProvider extends AppProvider {
  final List<Party> _fakeCustomers = [
    Party(
      id: 1,
      type: PartyType.customer,
      name: 'Ramesh Traders',
      phone: '9876543210',
      createdAt: DateTime(2026, 12, 8),
    ),
  ];

  final List<Product> _fakeProducts = [
    Product(
      id: 1,
      name: 'Basmati Rice 5kg',
      sku: 'RICE-001',
      category: 'Grocery',
      unit: 'bag',
      purchasePricePaise: 45000,
      sellingPricePaise: 50000,
    ),
  ];

  final List<Invoice> _fakeInvoices = [
    Invoice(
      id: 1,
      clientInvoiceId: 'inv_1',
      invoiceNumber: 'INV-0001',
      customerId: 1,
      customerName: 'Ramesh Traders',
      invoiceDate: DateTime.now(),
      status: InvoiceStatus.finalized,
      subtotalPaise: 100000,
      discountPaise: 0,
      totalPaise: 100000,
      paidPaise: 40000,
      paymentMethod: PaymentMethod.cash,
      items: [
        InvoiceItem(
          id: 1,
          invoiceId: 1,
          productId: 1,
          productName: 'Basmati Rice 5kg',
          unit: 'bag',
          quantity: 2,
          unitPricePaise: 50000,
        ),
      ],
    ),
  ];

  @override
  List<Party> get customers => List.unmodifiable(_fakeCustomers);

  @override
  List<Product> get products => List.unmodifiable(_fakeProducts);

  @override
  List<Invoice> get invoices => List.unmodifiable(_fakeInvoices);

  @override
  Future<void> initialize() async {}

  @override
  Future<String> generateNextInvoiceNumber() async =>
      'INV-${(_fakeInvoices.length + 1).toString().padLeft(4, '0')}';

  @override
  Future<int> createInvoice(Invoice invoice) async {
    final newId = _fakeInvoices.length + 1;
    _fakeInvoices.insert(0, invoice.copyWith(id: newId));
    notifyListeners();
    return newId;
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
  test('Invoice & InvoiceItem paise calculations and payment status', () {
    final item = InvoiceItem(
      productId: 1,
      productName: 'Tea 250g',
      unit: 'pack',
      quantity: 3,
      unitPricePaise: 12000,
      discountPaise: 1000,
    );
    expect(item.lineGrossPaise, 36000);
    expect(item.lineTotalPaise, 35000);

    final invoice = Invoice(
      clientInvoiceId: 'inv_test',
      invoiceNumber: 'INV-0001',
      customerId: 1,
      customerName: 'Ramesh Traders',
      invoiceDate: DateTime(2026, 12, 8),
      status: InvoiceStatus.finalized,
      subtotalPaise: 35000,
      discountPaise: 5000,
      totalPaise: 30000,
      paidPaise: 10000,
      items: [item],
    );

    expect(invoice.balanceDuePaise, 20000);
    expect(invoice.paymentStatus, PaymentStatus.partial);
    expect(invoice.copyWith(paidPaise: 0).paymentStatus, PaymentStatus.unpaid);
    expect(invoice.copyWith(paidPaise: 30000).paymentStatus, PaymentStatus.paid);
  });

  testWidgets('BillsScreen displays invoices and filters by search',
      (WidgetTester tester) async {
    final provider = FakeBillingAppProvider();
    await tester.pumpWidget(_wrapWithApp(provider, const BillsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('INV-0001'), findsOneWidget);
    expect(find.text('Partial'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'NONEXISTENT');
    await tester.pump();
    expect(find.text('INV-0001'), findsNothing);
    expect(find.text('No invoices yet'), findsOneWidget);
  });

    testWidgets(
    'InvoiceFormScreen validates customer and items before saving',
    (WidgetTester tester) async {
      final provider = FakeBillingAppProvider();

      await tester.pumpWidget(
        _wrapWithApp(provider, const InvoiceFormScreen()),
      );
      await tester.pumpAndSettle();

      final listScrollable = find.descendant(
        of: find.byKey(
          const Key('invoice_form_list_view'),
        ),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down &&
              widget.restorationId == null,
        ),
      );

      expect(listScrollable, findsOneWidget);

      final finalizeBtn = find.byKey(
        const Key('finalize_invoice_button'),
      );

      // Test 1: Without customer
      await tester.scrollUntilVisible(
        finalizeBtn,
        200,
        scrollable: listScrollable,
      );

      await tester.ensureVisible(finalizeBtn);
      await tester.pumpAndSettle();

      expect(finalizeBtn.hitTestable(), findsOneWidget);

      await tester.tap(finalizeBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Please select a customer'),
        findsOneWidget,
      );

      expect(provider.invoices.length, 1);

      // Remove first SnackBar
      final messenger = tester.state<ScaffoldMessengerState>(
        find.byType(ScaffoldMessenger),
      );

      messenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();

      // Select customer
      final customerDropdown =
          find.byType(DropdownButtonFormField<Party>);

      await tester.ensureVisible(customerDropdown);
      await tester.pumpAndSettle();

      await tester.tap(customerDropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ramesh Traders').last);
      await tester.pumpAndSettle();

      // Test 2: Without invoice items
      await tester.scrollUntilVisible(
        finalizeBtn,
        200,
        scrollable: listScrollable,
      );

      await tester.ensureVisible(finalizeBtn);
      await tester.pumpAndSettle();

      expect(finalizeBtn.hitTestable(), findsOneWidget);

      await tester.tap(finalizeBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Add at least one item'),
        findsOneWidget,
      );

      expect(provider.invoices.length, 1);
    },
  );
}
