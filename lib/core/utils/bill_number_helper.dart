class BillNumberHelper {
  /// Generates an uppercase prefix from the first letter of each word in [businessName].
  /// Example: "Mahadev General Store" -> "MGS", "Shree Ram Traders" -> "SRT".
  static String generatePrefixFromBusinessName(String businessName) {
    final words = businessName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final buffer = StringBuffer();
    for (final word in words) {
      final match = RegExp(r'[A-Za-z0-9]').firstMatch(word);
      if (match != null) {
        buffer.write(match.group(0)!.toUpperCase());
      }
    }

    final result = buffer.toString();
    return result.isEmpty ? 'INV' : result;
  }

  /// Formats a bill number with 3-digit zero padding up to 999,
  /// and natural digits from 1000 onwards (e.g., MGS001..MGS999, MGS1000).
  static String formatBillNumber(String prefix, int sequence) {
    final cleanPrefix = prefix.trim().toUpperCase();
    final effectivePrefix = cleanPrefix.isEmpty ? 'INV' : cleanPrefix;
    if (sequence < 1000) {
      return '$effectivePrefix${sequence.toString().padLeft(3, '0')}';
    }
    return '$effectivePrefix$sequence';
  }
}
