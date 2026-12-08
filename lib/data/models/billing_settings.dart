class BillingSettings {
  final bool useAutoPrefix;
  final String customPrefix;
  final String defaultPdfLanguage;
  final String defaultSmsLanguage;
  final bool autoGeneratePdf;
  final bool autoOpenSms;
  final String customSmsTemplate;
  final String thankYouMessage;
  final String? businessLogoPath;

  const BillingSettings({
    this.useAutoPrefix = true,
    this.customPrefix = '',
    this.defaultPdfLanguage = 'en',
    this.defaultSmsLanguage = 'en',
    this.autoGeneratePdf = true,
    this.autoOpenSms = false,
    this.customSmsTemplate = '',
    this.thankYouMessage = 'Thank you! Visit again.',
    this.businessLogoPath,
  });

  BillingSettings copyWith({
    bool? useAutoPrefix,
    String? customPrefix,
    String? defaultPdfLanguage,
    String? defaultSmsLanguage,
    bool? autoGeneratePdf,
    bool? autoOpenSms,
    String? customSmsTemplate,
    String? thankYouMessage,
    String? businessLogoPath,
    bool clearLogo = false,
  }) {
    return BillingSettings(
      useAutoPrefix: useAutoPrefix ?? this.useAutoPrefix,
      customPrefix: customPrefix ?? this.customPrefix,
      defaultPdfLanguage: defaultPdfLanguage ?? this.defaultPdfLanguage,
      defaultSmsLanguage: defaultSmsLanguage ?? this.defaultSmsLanguage,
      autoGeneratePdf: autoGeneratePdf ?? this.autoGeneratePdf,
      autoOpenSms: autoOpenSms ?? this.autoOpenSms,
      customSmsTemplate: customSmsTemplate ?? this.customSmsTemplate,
      thankYouMessage: thankYouMessage ?? this.thankYouMessage,
      businessLogoPath:
          clearLogo ? null : (businessLogoPath ?? this.businessLogoPath),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'useAutoPrefix': useAutoPrefix,
      'customPrefix': customPrefix,
      'defaultPdfLanguage': defaultPdfLanguage,
      'defaultSmsLanguage': defaultSmsLanguage,
      'autoGeneratePdf': autoGeneratePdf,
      'autoOpenSms': autoOpenSms,
      'customSmsTemplate': customSmsTemplate,
      'thankYouMessage': thankYouMessage,
      'businessLogoPath': businessLogoPath,
    };
  }

  factory BillingSettings.fromMap(Map<String, dynamic> map) {
    return BillingSettings(
      useAutoPrefix: (map['useAutoPrefix'] as bool?) ?? true,
      customPrefix: (map['customPrefix'] as String?) ?? '',
      defaultPdfLanguage: (map['defaultPdfLanguage'] as String?) ?? 'en',
      defaultSmsLanguage: (map['defaultSmsLanguage'] as String?) ?? 'en',
      autoGeneratePdf: (map['autoGeneratePdf'] as bool?) ?? true,
      autoOpenSms: (map['autoOpenSms'] as bool?) ?? false,
      customSmsTemplate: (map['customSmsTemplate'] as String?) ?? '',
      thankYouMessage:
          (map['thankYouMessage'] as String?) ?? 'Thank you! Visit again.',
      businessLogoPath: map['businessLogoPath'] as String?,
    );
  }
}
