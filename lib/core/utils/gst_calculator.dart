class GstTaxSplit {
  final int taxableValuePaise;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final int totalTaxPaise;
  final int grandTotalPaise;

  const GstTaxSplit({
    required this.taxableValuePaise,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    required this.totalTaxPaise,
    required this.grandTotalPaise,
  });
}

class GstCalculator {
  /// Computes integer-paise GST split.
  /// [isIntraState] = true splits tax equally into CGST + SGST;
  /// false assigns full tax to IGST.
  static GstTaxSplit compute({
    required int amountPaise,
    required double gstRatePercent,
    required bool isIntraState,
    bool taxInclusive = false,
  }) {
    if (gstRatePercent <= 0 || amountPaise <= 0) {
      return GstTaxSplit(
        taxableValuePaise: amountPaise,
        cgstPaise: 0,
        sgstPaise: 0,
        igstPaise: 0,
        totalTaxPaise: 0,
        grandTotalPaise: amountPaise,
      );
    }

    int taxable;
    int totalTax;
    if (taxInclusive) {
      taxable = (amountPaise * 100 / (100 + gstRatePercent)).round();
      totalTax = amountPaise - taxable;
    } else {
      taxable = amountPaise;
      totalTax = (amountPaise * gstRatePercent / 100).round();
    }

    int cgst = 0;
    int sgst = 0;
    int igst = 0;
    if (isIntraState) {
      cgst = totalTax ~/ 2;
      sgst = totalTax - cgst;
    } else {
      igst = totalTax;
    }

    return GstTaxSplit(
      taxableValuePaise: taxable,
      cgstPaise: cgst,
      sgstPaise: sgst,
      igstPaise: igst,
      totalTaxPaise: totalTax,
      grandTotalPaise: taxable + totalTax,
    );
  }
}
