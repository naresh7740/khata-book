import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../providers/app_provider.dart';
import 'bills_screen.dart';
import 'home_tab_screen.dart';
import 'khata_tab_screen.dart';
import 'product_catalogue_screen.dart';
import 'settings_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  int _currentIndex = 0;
  int _khataInitialTab = 0;

  void _openKhataTab(int tabIndex) {
    setState(() {
      _khataInitialTab = tabIndex;
      _currentIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final bizName = provider.businessProfile?.businessName ?? l10n.get('appName');

    final pages = [
      HomeTabScreen(
        onOpenCustomers: () => _openKhataTab(0),
        onOpenSuppliers: () => _openKhataTab(1),
        onOpenTransactions: () => _openKhataTab(2),
        onOpenStock: () => setState(() => _currentIndex = 3),
      ),
      KhataTabScreen(
        key: ValueKey(_khataInitialTab),
        initialTabIndex: _khataInitialTab,
      ),
      const BillsScreen(),
      const ProductCatalogueScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          bizName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.get('home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: l10n.get('khata'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_outlined),
            selectedIcon: const Icon(Icons.receipt),
            label: l10n.get('bills'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(Icons.inventory_2),
            label: l10n.get('stock'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz_outlined),
            selectedIcon: const Icon(Icons.more_horiz),
            label: l10n.get('more'),
          ),
        ],
      ),
    );
  }
}
