import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/invoice.dart';

class SmsLaunchResult {
  final bool launched;
  final String? errorKey;

  const SmsLaunchResult({required this.launched, this.errorKey});
}

class SmsHelper {
  /// Validates and normalizes an Indian mobile number to `+91XXXXXXXXXX`.
  /// Returns null if missing or invalid.
  static String? normalizeIndianMobile(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.isEmpty) return null;

    if (RegExp(r'^\+91[6-9]\d{9}$').hasMatch(cleaned)) {
      return cleaned;
    }
    if (RegExp(r'^91[6-9]\d{9}$').hasMatch(cleaned)) {
      return '+$cleaned';
    }
    if (RegExp(r'^[6-9]\d{9}$').hasMatch(cleaned)) {
      return '+91$cleaned';
    }
    return null;
  }

  static String _formatRs(int paise) {
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final rem = abs % 100;
    final formattedRupees = NumberFormat('#,##,##0', 'en_IN').format(rupees);
    final sign = paise < 0 ? '-' : '';
    return '${sign}Rs. $formattedRupees.${rem.toString().padLeft(2, '0')}';
  }

  static String buildSmsMessage({
    required Invoice invoice,
    required String businessName,
    String languageCode = 'en',
    String customTemplate = '',
    String thankYouMessage = 'Thank you! Visit again.',
  }) {
    final dateStr = DateFormat('dd/MM/yyyy').format(invoice.invoiceDate);
    final totalStr = _formatRs(invoice.totalPaise);
    final receivedStr = _formatRs(invoice.paidPaise);
    final balanceStr = _formatRs(invoice.balanceDuePaise);
    final methodStr = invoice.paymentMethod.name[0].toUpperCase() +
        invoice.paymentMethod.name.substring(1);

    if (customTemplate.trim().isNotEmpty) {
      return customTemplate
          .replaceAll('{customerName}', invoice.customerName)
          .replaceAll('{businessName}', businessName)
          .replaceAll('{billNumber}', invoice.invoiceNumber)
          .replaceAll('{date}', dateStr)
          .replaceAll('{total}', totalStr)
          .replaceAll('{received}', receivedStr)
          .replaceAll('{balanceDue}', balanceStr)
          .replaceAll('{paymentMethod}', methodStr)
          .replaceAll('{thankYou}', thankYouMessage);
    }

    switch (languageCode) {
      case 'hi':
        return 'प्रिय ${invoice.customerName},\n\n'
            '$businessName में खरीदारी के लिए धन्यवाद।\n\n'
            'बिल नं: ${invoice.invoiceNumber}\n'
            'दिनांक: $dateStr\n'
            'कुल राशि: $totalStr\n'
            'प्राप्त: $receivedStr\n'
            'बकाया: $balanceStr\n'
            'भुगतान: $methodStr\n\n'
            '$thankYouMessage\n\n'
            'Powered by BizKhata';
      case 'gu':
        return 'પ્રિય ${invoice.customerName},\n\n'
            '$businessName માં ખરીદી બદલ આભાર.\n\n'
            'બિલ નં: ${invoice.invoiceNumber}\n'
            'તારીખ: $dateStr\n'
            'કુલ રકમ: $totalStr\n'
            'મળેલ: $receivedStr\n'
            'બાકી: $balanceStr\n'
            'ચુકવણી: $methodStr\n\n'
            '$thankYouMessage\n\n'
            'Powered by BizKhata';
      case 'en':
      default:
        return 'Dear ${invoice.customerName},\n\n'
            'Thank you for shopping at $businessName.\n\n'
            'Bill No: ${invoice.invoiceNumber}\n'
            'Date: $dateStr\n'
            'Total Amount: $totalStr\n'
            'Received: $receivedStr\n'
            'Balance Due: $balanceStr\n'
            'Payment Method: $methodStr\n\n'
            '$thankYouMessage\n\n'
            'Powered by BizKhata';
    }
  }

  static String buildPaymentReminderMessage({
    required String customerName,
    required String businessName,
    required int outstandingPaise,
    String languageCode = 'en',
  }) {
    final amtStr = _formatRs(outstandingPaise);
    switch (languageCode) {
      case 'hi':
        return 'प्रिय $customerName,\n\n'
            '$businessName के साथ आपका बकाया शेष $amtStr है।\n\n'
            'कृपया अपना बकाया भुगतान जल्द से जल्द करें।\n\n'
            'धन्यवाद।\nPowered by BizKhata';
      case 'gu':
        return 'પ્રિય $customerName,\n\n'
            '$businessName સાથે તમારી બાકી રકમ $amtStr છે.\n\n'
            'કૃપા કરીને તમારી બાકી ચુકવણી જલ્દીથી પૂર્ણ કરો.\n\n'
            'આભાર.\nPowered by BizKhata';
      case 'en':
      default:
        return 'Dear $customerName,\n\n'
            'Your outstanding balance with $businessName is $amtStr.\n\n'
            'Kindly clear your pending payment.\n\n'
            'Thank you.\nPowered by BizKhata';
    }
  }

  static Future<SmsLaunchResult> openSmsComposer({
    required String? rawPhone,
    required String message,
  }) async {
    final normalized = normalizeIndianMobile(rawPhone);
    if (normalized == null) {
      return const SmsLaunchResult(
        launched: false,
        errorKey: 'invalidCustomerPhone',
      );
    }

    final uri = Uri(
      scheme: 'sms',
      path: normalized,
      queryParameters: {'body': message},
    );

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return SmsLaunchResult(
        launched: ok,
        errorKey: ok ? null : 'smsOpenFailed',
      );
    } catch (_) {
      return const SmsLaunchResult(
        launched: false,
        errorKey: 'smsOpenFailed',
      );
    }
  }
}
