import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../data/models/billing_settings.dart';
import '../../providers/app_provider.dart';

class InvoiceSmsSettingsScreen extends StatefulWidget {
  const InvoiceSmsSettingsScreen({super.key});

  @override
  State<InvoiceSmsSettingsScreen> createState() =>
      _InvoiceSmsSettingsScreenState();
}

class _InvoiceSmsSettingsScreenState extends State<InvoiceSmsSettingsScreen> {
  late bool _useAutoPrefix;
  late TextEditingController _customPrefixCtrl;
  late String _pdfLang;
  late String _smsLang;
  late bool _autoGeneratePdf;
  late bool _autoOpenSms;
  late TextEditingController _customSmsTemplateCtrl;
  late TextEditingController _thankYouCtrl;
  late TextEditingController _logoPathCtrl;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppProvider>().billingSettings;
    _useAutoPrefix = s.useAutoPrefix;
    _customPrefixCtrl = TextEditingController(text: s.customPrefix);
    _pdfLang = s.defaultPdfLanguage;
    _smsLang = s.defaultSmsLanguage;
    _autoGeneratePdf = s.autoGeneratePdf;
    _autoOpenSms = s.autoOpenSms;
    _customSmsTemplateCtrl = TextEditingController(text: s.customSmsTemplate);
    _thankYouCtrl = TextEditingController(text: s.thankYouMessage);
    _logoPathCtrl = TextEditingController(text: s.businessLogoPath ?? '');
  }

  @override
  void dispose() {
    _customPrefixCtrl.dispose();
    _customSmsTemplateCtrl.dispose();
    _thankYouCtrl.dispose();
    _logoPathCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final logo = _logoPathCtrl.text.trim();
    final updated = BillingSettings(
      useAutoPrefix: _useAutoPrefix,
      customPrefix: _customPrefixCtrl.text.trim().toUpperCase(),
      defaultPdfLanguage: _pdfLang,
      defaultSmsLanguage: _smsLang,
      autoGeneratePdf: _autoGeneratePdf,
      autoOpenSms: _autoOpenSms,
      customSmsTemplate: _customSmsTemplateCtrl.text,
      thankYouMessage: _thankYouCtrl.text.trim().isEmpty
          ? 'Thank you! Visit again.'
          : _thankYouCtrl.text.trim(),
      businessLogoPath: logo.isEmpty ? null : logo,
    );
    await context.read<AppProvider>().updateBillingSettings(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.get('settingsSaved'))),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.get('invoiceSmsSettings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(l10n.get('autoBillPrefix')),
            subtitle: Text('${l10n.get('activePrefix')}: ${provider.activeBillPrefix}'),
            value: _useAutoPrefix,
            onChanged: (v) => setState(() => _useAutoPrefix = v),
          ),
          if (!_useAutoPrefix) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _customPrefixCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: l10n.get('customBillPrefix'),
                hintText: 'MGS',
              ),
            ),
          ],
          const SizedBox(height: 8),
          FutureBuilder<String>(
            future: provider.getNextBillNumberPreview(),
            builder: (context, snap) {
              return ListTile(
                leading: const Icon(Icons.tag),
                title: Text(l10n.get('nextBillNumberPreview')),
                trailing: Text(
                  snap.data ?? '...',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              );
            },
          ),
          const Divider(),
          DropdownButtonFormField<String>(
            value: _pdfLang,
            decoration: InputDecoration(labelText: l10n.get('defaultPdfLang')),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)')),
              DropdownMenuItem(value: 'gu', child: Text('ગુજરાતી (Gujarati)')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _pdfLang = v);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _smsLang,
            decoration: InputDecoration(labelText: l10n.get('defaultSmsLang')),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)')),
              DropdownMenuItem(value: 'gu', child: Text('ગુજરાતી (Gujarati)')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _smsLang = v);
            },
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: Text(l10n.get('autoGeneratePdf')),
            value: _autoGeneratePdf,
            onChanged: (v) => setState(() => _autoGeneratePdf = v),
          ),
          SwitchListTile(
            title: Text(l10n.get('autoOpenSms')),
            value: _autoOpenSms,
            onChanged: (v) => setState(() => _autoOpenSms = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _thankYouCtrl,
            decoration: InputDecoration(
              labelText: l10n.get('thankYouMessage'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _customSmsTemplateCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: l10n.get('customSmsTemplate'),
              hintText:
                  '{customerName}, {businessName}, {billNumber}, {total}, {received}, {balanceDue}',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _logoPathCtrl,
            decoration: InputDecoration(
              labelText: l10n.get('businessLogoPath'),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: Text(l10n.get('save')),
          ),
        ],
      ),
    );
  }
}
