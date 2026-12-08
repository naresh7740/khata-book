import 'package:flutter/material.dart';
import '../../data/models/expense.dart';
import '../../data/models/invoice.dart';
import '../../data/models/invoice_payment.dart';
import '../../data/models/khata_transaction.dart';
import '../../data/models/party.dart';
import '../../data/models/product.dart';
import '../../data/models/stock_movement.dart';

enum ReportDatePreset {
  today,
  yesterday,
  thisWeek,
  lastWeek,
  thisMonth,
  lastMonth,
  thisFinancialYear,
  lastFinancialYear,
  custom,
}

class SalesReportSummary {
  final int invoiceCount;
  final int grossSalesPaise;
  final int totalDiscountPaise;
  final int netSalesPaise;
  final int averageInvoicePaise;
  final int paidCount;
  final int partialCount;
  final int unpaidCount;
  final double totalProductsSold;
  final Map<DateTime, int> dailySalesPaise;

  const SalesReportSummary({
    required this.invoiceCount,
    required this.grossSalesPaise,
    required this.totalDiscountPaise,
    required this.netSalesPaise,
    required this.averageInvoicePaise,
    required this.paidCount,
    required this.partialCount,
    required this.unpaidCount,
    required this.totalProductsSold,
    required this.dailySalesPaise,
  });
}

class CollectionReportSummary {
  final int totalCollectionPaise;
  final Map<PaymentMethod, int> byMethodPaise;
  final int invoicePaymentsPaise;
  final int manualPaymentsPaise;

  const CollectionReportSummary({
    required this.totalCollectionPaise,
    required this.byMethodPaise,
    required this.invoicePaymentsPaise,
    required this.manualPaymentsPaise,
  });
}

class ProductSalesRow {
  final int? productId;
  final String productName;
  final String category;
  final String unit;
  final double qtySold;
  final int grossSalesPaise;
  final int discountPaise;
  final int netSalesPaise;
  final int? cogsPaise;
  final int? grossProfitPaise;
  final bool hasCompleteCost;
  final double? currentStock;

  const ProductSalesRow({
    required this.productId,
    required this.productName,
    required this.category,
    required this.unit,
    required this.qtySold,
    required this.grossSalesPaise,
    required this.discountPaise,
    required this.netSalesPaise,
    required this.cogsPaise,
    required this.grossProfitPaise,
    required this.hasCompleteCost,
    required this.currentStock,
  });
}

class CustomerReportRow {
  final Party customer;
  final int invoiceSalesPaise;
  final int totalPaymentsPaise;
  final int invoiceOutstandingPaise;
  final int invoiceCount;
  final DateTime? lastTxnDate;

  const CustomerReportRow({
    required this.customer,
    required this.invoiceSalesPaise,
    required this.totalPaymentsPaise,
    required this.invoiceOutstandingPaise,
    required this.invoiceCount,
    required this.lastTxnDate,
  });
}

class ProfitLossSummary {
  final int grossSalesPaise;
  final int salesDiscountsPaise;
  final int netSalesPaise;
  final int? cogsPaise;
  final int? grossProfitPaise;
  final int operatingExpensesPaise;
  final int? estimatedNetProfitPaise;
  final double? grossMarginPercent;
  final double? netMarginPercent;
  final bool hasCompleteCost;

  const ProfitLossSummary({
    required this.grossSalesPaise,
    required this.salesDiscountsPaise,
    required this.netSalesPaise,
    required this.cogsPaise,
    required this.grossProfitPaise,
    required this.operatingExpensesPaise,
    required this.estimatedNetProfitPaise,
    required this.grossMarginPercent,
    required this.netMarginPercent,
    required this.hasCompleteCost,
  });
}

class StockReportRow {
  final Product product;
  final double stockAdded;
  final double stockSold;
  final double stockAdjusted;
  final int stockValuePaise;
  final bool isLowStock;
  final bool isOutOfStock;

  const StockReportRow({
    required this.product,
    required this.stockAdded,
    required this.stockSold,
    required this.stockAdjusted,
    required this.stockValuePaise,
    required this.isLowStock,
    required this.isOutOfStock,
  });
}

class ReportCalculator {
  static DateTimeRange resolveDateRange(
    ReportDatePreset preset, {
    DateTime? now,
    DateTimeRange? customRange,
  }) {
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59, 999);

    switch (preset) {
      case ReportDatePreset.today:
        return DateTimeRange(start: todayStart, end: todayEnd);
      case ReportDatePreset.yesterday:
        final y = todayStart.subtract(const Duration(days: 1));
        return DateTimeRange(
          start: y,
          end: DateTime(y.year, y.month, y.day, 23, 59, 59, 999),
        );
      case ReportDatePreset.thisWeek:
        final start = todayStart.subtract(Duration(days: ref.weekday - 1));
        return DateTimeRange(start: start, end: todayEnd);
      case ReportDatePreset.lastWeek:
        final thisWeekStart =
            todayStart.subtract(Duration(days: ref.weekday - 1));
        final start = thisWeekStart.subtract(const Duration(days: 7));
        final end = thisWeekStart.subtract(const Duration(milliseconds: 1));
        return DateTimeRange(start: start, end: end);
      case ReportDatePreset.thisMonth:
        return DateTimeRange(
          start: DateTime(ref.year, ref.month, 1),
          end: todayEnd,
        );
      case ReportDatePreset.lastMonth:
        final firstThisMonth = DateTime(ref.year, ref.month, 1);
        final lastDayPrev = firstThisMonth.subtract(const Duration(days: 1));
        return DateTimeRange(
          start: DateTime(lastDayPrev.year, lastDayPrev.month, 1),
          end: DateTime(
              lastDayPrev.year, lastDayPrev.month, lastDayPrev.day, 23, 59, 59, 999),
        );
      case ReportDatePreset.thisFinancialYear:
        final fyStartYear = ref.month >= 4 ? ref.year : ref.year - 1;
        return DateTimeRange(
          start: DateTime(fyStartYear, 4, 1),
          end: todayEnd,
        );
      case ReportDatePreset.lastFinancialYear:
        final fyStartYear = (ref.month >= 4 ? ref.year : ref.year - 1) - 1;
        return DateTimeRange(
          start: DateTime(fyStartYear, 4, 1),
          end: DateTime(fyStartYear + 1, 3, 31, 23, 59, 59, 999),
        );
      case ReportDatePreset.custom:
        if (customRange != null) {
          return DateTimeRange(
            start: DateTime(customRange.start.year, customRange.start.month,
                customRange.start.day),
            end: DateTime(customRange.end.year, customRange.end.month,
                customRange.end.day, 23, 59, 59, 999),
          );
        }
        return DateTimeRange(start: todayStart, end: todayEnd);
    }
  }

  static bool _inRange(DateTime dt, DateTimeRange range) {
    return !dt.isBefore(range.start) && !dt.isAfter(range.end);
  }

  static SalesReportSummary computeSalesReport(
    List<Invoice> allInvoices,
    DateTimeRange range,
  ) {
    final finalized = allInvoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            _inRange(i.invoiceDate, range))
        .toList();

    int gross = 0;
    int discount = 0;
    int net = 0;
    int paid = 0;
    int partial = 0;
    int unpaid = 0;
    double qtySold = 0.0;
    final Map<DateTime, int> daily = {};

    for (final inv in finalized) {
      gross += inv.subtotalPaise;
      final itemDisc =
          inv.items.fold<int>(0, (s, item) => s + item.discountPaise);
      discount += inv.discountPaise + itemDisc;
      net += inv.totalPaise;

      switch (inv.paymentStatus) {
        case PaymentStatus.paid:
          paid++;
          break;
        case PaymentStatus.partial:
          partial++;
          break;
        case PaymentStatus.unpaid:
          unpaid++;
          break;
      }

      for (final item in inv.items) {
        qtySold += item.quantity;
      }

      final dayKey = DateTime(
          inv.invoiceDate.year, inv.invoiceDate.month, inv.invoiceDate.day);
      daily[dayKey] = (daily[dayKey] ?? 0) + inv.totalPaise;
    }

    final avg = finalized.isEmpty ? 0 : (net ~/ finalized.length);

    return SalesReportSummary(
      invoiceCount: finalized.length,
      grossSalesPaise: gross,
      totalDiscountPaise: discount,
      netSalesPaise: net,
      averageInvoicePaise: avg,
      paidCount: paid,
      partialCount: partial,
      unpaidCount: unpaid,
      totalProductsSold: qtySold,
      dailySalesPaise: daily,
    );
  }

  static CollectionReportSummary computeCollectionReport({
    required List<InvoicePayment> invoicePayments,
    required List<KhataTransaction> transactions,
    required DateTimeRange range,
  }) {
    final Map<PaymentMethod, int> byMethod = {
      for (final m in PaymentMethod.values) m: 0,
    };
    int invPayTotal = 0;
    int manualPayTotal = 0;

    for (final p in invoicePayments) {
      if (_inRange(p.paymentDate, range)) {
        invPayTotal += p.amountPaise;
        byMethod[p.paymentMethod] =
            (byMethod[p.paymentMethod] ?? 0) + p.amountPaise;
      }
    }

    // Only manual Jama entries (never double-count invoice_payment transactions)
    for (final t in transactions) {
      if (t.type == TransactionType.jama &&
          t.entrySource == 'manual' &&
          _inRange(t.timestamp, range)) {
        manualPayTotal += t.amountPaise;
        byMethod[PaymentMethod.other] =
            (byMethod[PaymentMethod.other] ?? 0) + t.amountPaise;
      }
    }

    return CollectionReportSummary(
      totalCollectionPaise: invPayTotal + manualPayTotal,
      byMethodPaise: byMethod,
      invoicePaymentsPaise: invPayTotal,
      manualPaymentsPaise: manualPayTotal,
    );
  }

  static List<ProductSalesRow> computeProductSalesReport({
    required List<Invoice> allInvoices,
    required List<Product> products,
    required DateTimeRange range,
  }) {
    final productById = {for (final p in products) if (p.id != null) p.id!: p};
    final Map<String, _ProductAcc> accMap = {};

    for (final inv in allInvoices) {
      if (inv.status != InvoiceStatus.finalized ||
          !_inRange(inv.invoiceDate, range)) {
        continue;
      }
      for (final item in inv.items) {
        final key = item.productId != null
            ? 'id_${item.productId}'
            : 'name_${item.productName}';
        final acc = accMap.putIfAbsent(
          key,
          () => _ProductAcc(
            productId: item.productId,
            productName: item.productName,
            category: productById[item.productId]?.category ?? '-',
            unit: item.unit,
            currentStock: productById[item.productId]?.currentStock,
          ),
        );
        acc.qtySold += item.quantity;
        acc.grossSalesPaise += item.lineGrossPaise;
        acc.discountPaise += item.discountPaise;
        acc.netSalesPaise += item.lineTotalPaise;
        if (item.purchasePricePaise != null) {
          acc.cogsPaise += (item.quantity * item.purchasePricePaise!).round();
        } else {
          acc.hasCompleteCost = false;
        }
      }
    }

    final list = accMap.values.map((a) {
      return ProductSalesRow(
        productId: a.productId,
        productName: a.productName,
        category: a.category,
        unit: a.unit,
        qtySold: a.qtySold,
        grossSalesPaise: a.grossSalesPaise,
        discountPaise: a.discountPaise,
        netSalesPaise: a.netSalesPaise,
        cogsPaise: a.hasCompleteCost ? a.cogsPaise : null,
        grossProfitPaise:
            a.hasCompleteCost ? (a.netSalesPaise - a.cogsPaise) : null,
        hasCompleteCost: a.hasCompleteCost,
        currentStock: a.currentStock,
      );
    }).toList();

    list.sort((a, b) => b.netSalesPaise.compareTo(a.netSalesPaise));
    return list;
  }

  static List<CustomerReportRow> computeCustomerReport({
    required List<Party> customers,
    required List<Invoice> allInvoices,
    required List<KhataTransaction> transactions,
    required DateTimeRange range,
  }) {
    return customers.map((c) {
      final custInvoices = allInvoices.where((i) =>
          i.customerId == c.id &&
          i.status == InvoiceStatus.finalized &&
          _inRange(i.invoiceDate, range));

      int sales = 0;
      int invCount = 0;
      int outstanding = 0;
      for (final i in custInvoices) {
        sales += i.totalPaise;
        invCount++;
        outstanding += i.balanceDuePaise;
      }

      final custTxns = transactions.where((t) => t.partyId == c.id);
      int payments = 0;
      DateTime? lastDate;
      for (final t in custTxns) {
        if (lastDate == null || t.timestamp.isAfter(lastDate)) {
          lastDate = t.timestamp;
        }
        if (t.type == TransactionType.jama && _inRange(t.timestamp, range)) {
          payments += t.amountPaise;
        }
      }

      return CustomerReportRow(
        customer: c,
        invoiceSalesPaise: sales,
        totalPaymentsPaise: payments,
        invoiceOutstandingPaise: outstanding,
        invoiceCount: invCount,
        lastTxnDate: lastDate,
      );
    }).toList()
      ..sort((a, b) => b.invoiceSalesPaise.compareTo(a.invoiceSalesPaise));
  }

  static List<StockReportRow> computeStockReport({
    required List<Product> products,
    required List<StockMovement> movements,
  }) {
    return products.where((p) => !p.isArchived).map((p) {
      double added = 0;
      double sold = 0;
      double adjusted = 0;
      for (final m in movements.where((m) => m.productId == p.id)) {
        switch (m.movementType) {
          case StockMovementType.stockIn:
          case StockMovementType.opening:
            added += m.quantityDelta;
            break;
          case StockMovementType.sale:
            sold += m.quantityDelta.abs();
            break;
          case StockMovementType.stockOut:
          case StockMovementType.adjustment:
          case StockMovementType.saleReversal:
            adjusted += m.quantityDelta;
            break;
        }
      }
      final isOut = p.trackInventory && p.currentStock <= 0;
      final isLow = p.trackInventory &&
          p.currentStock > 0 &&
          p.lowStockAlert > 0 &&
          p.currentStock <= p.lowStockAlert;
      final val = p.trackInventory && p.currentStock > 0
          ? (p.currentStock * p.purchasePricePaise).round()
          : 0;

      return StockReportRow(
        product: p,
        stockAdded: added,
        stockSold: sold,
        stockAdjusted: adjusted,
        stockValuePaise: val,
        isLowStock: isLow,
        isOutOfStock: isOut,
      );
    }).toList();
  }

  static ProfitLossSummary computeProfitLoss({
    required List<Invoice> allInvoices,
    required List<Expense> expenses,
    required DateTimeRange range,
  }) {
    final sales = computeSalesReport(allInvoices, range);
    int cogs = 0;
    bool completeCost = true;

    for (final inv in allInvoices) {
      if (inv.status != InvoiceStatus.finalized ||
          !_inRange(inv.invoiceDate, range)) {
        continue;
      }
      for (final item in inv.items) {
        if (item.purchasePricePaise != null) {
          cogs += (item.quantity * item.purchasePricePaise!).round();
        } else {
          completeCost = false;
        }
      }
    }

    final operatingExp = expenses
        .where((e) => !e.isVoided && _inRange(e.expenseDate, range))
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final grossProfit = completeCost ? (sales.netSalesPaise - cogs) : null;
    final netProfit =
        grossProfit != null ? (grossProfit - operatingExp) : null;

    final grossMargin = (grossProfit != null && sales.netSalesPaise > 0)
        ? (grossProfit * 100.0 / sales.netSalesPaise)
        : null;
    final netMargin = (netProfit != null && sales.netSalesPaise > 0)
        ? (netProfit * 100.0 / sales.netSalesPaise)
        : null;

    return ProfitLossSummary(
      grossSalesPaise: sales.grossSalesPaise,
      salesDiscountsPaise: sales.totalDiscountPaise,
      netSalesPaise: sales.netSalesPaise,
      cogsPaise: completeCost ? cogs : null,
      grossProfitPaise: grossProfit,
      operatingExpensesPaise: operatingExp,
      estimatedNetProfitPaise: netProfit,
      grossMarginPercent: grossMargin,
      netMarginPercent: netMargin,
      hasCompleteCost: completeCost,
    );
  }
}

class _ProductAcc {
  final int? productId;
  final String productName;
  final String category;
  final String unit;
  final double? currentStock;
  double qtySold = 0;
  int grossSalesPaise = 0;
  int discountPaise = 0;
  int netSalesPaise = 0;
  int cogsPaise = 0;
  bool hasCompleteCost = true;

  _ProductAcc({
    required this.productId,
    required this.productName,
    required this.category,
    required this.unit,
    required this.currentStock,
  });
}
