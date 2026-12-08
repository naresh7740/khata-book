import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _inrWholeFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  /// Formats integer paise into INR string (e.g., 123450 -> ₹1,234.50).
  static String formatPaise(int paise, {bool showSign = false}) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remPaise = absPaise % 100;

    final formatted = remPaise == 0
        ? _inrWholeFormat.format(rupees)
        : _inrFormat.format(absPaise / 100.0);

    if (isNegative) return '-$formatted';
    if (showSign && paise > 0) return '+$formatted';
    return formatted;
  }

  /// Safely parses a decimal rupee string (e.g., "123.45" or "123") into integer paise
  /// without floating-point precision loss. Returns null if invalid.
  static int? parseRupeesToPaise(String input) {
    final trimmed = input.trim().replaceAll(',', '').replaceAll('₹', '');
    if (trimmed.isEmpty) return null;

    final regex = RegExp(r'^\d+(\.\d{1,2})?$');
    if (!regex.hasMatch(trimmed)) return null;

    final parts = trimmed.split('.');
    final rupees = int.tryParse(parts[0]);
    if (rupees == null) return null;

    int paisePart = 0;
    if (parts.length == 2) {
      final pStr = parts[1].padRight(2, '0');
      paisePart = int.tryParse(pStr) ?? 0;
    }

    return rupees * 100 + paisePart;
  }
}
