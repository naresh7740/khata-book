import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter (integer paise)', () {
    test('parses whole and decimal rupees into exact integer paise', () {
      expect(CurrencyFormatter.parseRupeesToPaise('100'), 10000);
      expect(CurrencyFormatter.parseRupeesToPaise('100.5'), 10050);
      expect(CurrencyFormatter.parseRupeesToPaise('100.50'), 10050);
      expect(CurrencyFormatter.parseRupeesToPaise('0.01'), 1);
      expect(CurrencyFormatter.parseRupeesToPaise('1,234.56'), 123456);
    });

    test('rejects invalid rupee inputs', () {
      expect(CurrencyFormatter.parseRupeesToPaise(''), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('-50'), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('12.345'), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('abc'), isNull);
    });

    test('formats integer paise to INR string', () {
      expect(CurrencyFormatter.formatPaise(10000), '₹100');
      expect(CurrencyFormatter.formatPaise(10050), '₹100.50');
      expect(CurrencyFormatter.formatPaise(-25000), '-₹250');
      expect(CurrencyFormatter.formatPaise(5000, showSign: true), '+₹50');
    });
  });
}
