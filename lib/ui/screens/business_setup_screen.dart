import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../data/models/business_profile.dart';
import '../../providers/app_provider.dart';
import 'home_dashboard_screen.dart';

class BusinessSetupScreen extends StatefulWidget {
  final bool isInitialSetup;

  const BusinessSetupScreen({super.key, this.isInitialSetup = false});

  @override
  State<BusinessSetupScreen> createState() => _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends State<BusinessSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    final existing = provider.businessProfile;
    if (existing != null) {
      _businessNameCtrl.text = existing.businessName;
      _ownerNameCtrl.text = existing.ownerName;
      _phoneCtrl.text = existing.phone;
      _gstinCtrl.text = existing.gstin ?? '';
      _addressCtrl.text = existing.address ?? '';
    } else if (provider.loggedInPhone != null) {
      _phoneCtrl.text = provider.loggedInPhone!;
    }
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _phoneCtrl.dispose();
    _gstinCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final profile = BusinessProfile(
      businessName: _businessNameCtrl.text.trim(),
      ownerName: _ownerNameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      gstin: _gstinCtrl.text.trim().isEmpty ? null : _gstinCtrl.text.trim(),
      address:
          _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
      updatedAt: DateTime.now(),
    );

    await context.read<AppProvider>().saveBusinessProfile(profile);
    if (!mounted) return;
    setState(() => _saving = false);

    if (widget.isInitialSetup) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeDashboardScreen()),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.get('businessSetup')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _businessNameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.get('businessName'),
                  prefixIcon: const Icon(Icons.storefront),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.get('requiredField') : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ownerNameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.get('ownerName'),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.get('requiredField') : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.get('phone'),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.get('requiredField') : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _gstinCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: l10n.get('gstinOptional'),
                  prefixIcon: const Icon(Icons.receipt_long_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.get('addressOptional'),
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.get('saveContinue')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
