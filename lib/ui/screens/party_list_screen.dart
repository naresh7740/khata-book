import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/party.dart';
import '../../providers/app_provider.dart';
import 'party_detail_screen.dart';

class PartyListScreen extends StatefulWidget {
  final PartyType partyType;

  const PartyListScreen({super.key, required this.partyType});

  @override
  State<PartyListScreen> createState() => _PartyListScreenState();
}

class _PartyListScreenState extends State<PartyListScreen> {
  String _query = '';

  Future<void> _showAddPartyDialog() async {
    final l10n = AppLocalizations.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final openingCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.partyType == PartyType.customer
            ? l10n.get('addCustomer')
            : l10n.get('addSupplier')),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: l10n.get('name')),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.get('requiredField')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l10n.get('phone')),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.get('requiredField')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: openingCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    InputDecoration(labelText: l10n.get('openingBalance')),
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
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final openingPaise =
                  CurrencyFormatter.parseRupeesToPaise(openingCtrl.text) ?? 0;
              final party = Party(
                type: widget.partyType,
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                openingBalancePaise: openingPaise,
                createdAt: DateTime.now(),
              );
              await context.read<AppProvider>().addParty(party);
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: Text(l10n.get('save')),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();
    final parties = widget.partyType == PartyType.customer
        ? provider.customers
        : provider.suppliers;

    final filtered = parties.where((p) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) || p.phone.contains(q);
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: l10n.get('searchParties'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      widget.partyType == PartyType.customer
                          ? l10n.get('noCustomers')
                          : l10n.get('noSuppliers'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final p = filtered[index];
                      final bal = p.currentBalancePaise;
                      final color = bal > 0
                          ? AppTheme.udharColor
                          : bal < 0
                              ? AppTheme.jamaColor
                              : Colors.grey;
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                          ),
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(p.phone),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              CurrencyFormatter.formatPaise(bal.abs()),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: color,
                              ),
                            ),
                            Text(
                              bal > 0
                                  ? l10n.get('youWillGet')
                                  : bal < 0
                                      ? l10n.get('youWillGive')
                                      : l10n.get('settled'),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PartyDetailScreen(party: p),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddPartyDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(widget.partyType == PartyType.customer
            ? l10n.get('addCustomer')
            : l10n.get('addSupplier')),
      ),
    );
  }
}
