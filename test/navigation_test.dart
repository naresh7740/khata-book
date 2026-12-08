import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bizkhata/core/l10n/app_localizations.dart';
import 'package:bizkhata/providers/app_provider.dart';
import 'package:bizkhata/ui/screens/bills_screen.dart';
import 'package:bizkhata/ui/screens/home_dashboard_screen.dart';
import 'package:bizkhata/ui/screens/home_tab_screen.dart';
import 'package:bizkhata/ui/screens/khata_tab_screen.dart';
import 'package:bizkhata/ui/screens/product_catalogue_screen.dart';
import 'package:bizkhata/ui/screens/settings_screen.dart';

class FakeNavAppProvider extends AppProvider {
  @override
  Future<void> initialize() async {}
}

void main() {
  testWidgets('HomeDashboardScreen navigates across all 5 bottom tabs',
      (WidgetTester tester) async {
    final provider = FakeNavAppProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: provider,
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: HomeDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Home tab
    expect(find.byType(HomeTabScreen), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);

    // 2. Khata tab
    await tester.tap(find.text('Khata'));
    await tester.pumpAndSettle();
    expect(find.byType(KhataTabScreen), findsOneWidget);
    expect(find.text('Customers'), findsOneWidget);
    expect(find.text('Suppliers'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);

    // 3. Bills tab
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.byType(BillsScreen), findsOneWidget);

    // 4. Stock tab (Product Catalogue)
    await tester.tap(find.text('Stock'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductCatalogueScreen), findsOneWidget);

    // 5. More tab (Settings)
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
