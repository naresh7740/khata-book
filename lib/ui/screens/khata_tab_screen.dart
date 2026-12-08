import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../data/models/party.dart';
import 'party_list_screen.dart';
import 'transaction_history_screen.dart';

class KhataTabScreen extends StatelessWidget {
  final int initialTabIndex;

  const KhataTabScreen({super.key, this.initialTabIndex = 0});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 3,
      initialIndex: initialTabIndex,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: l10n.get('customers')),
              Tab(text: l10n.get('suppliers')),
              Tab(text: l10n.get('transactions')),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                PartyListScreen(partyType: PartyType.customer),
                PartyListScreen(partyType: PartyType.supplier),
                TransactionHistoryScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
