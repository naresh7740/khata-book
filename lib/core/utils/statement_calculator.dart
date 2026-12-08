import 'package:flutter/material.dart';
import '../../data/models/khata_transaction.dart';
import '../../data/models/party.dart';
import 'report_calculator.dart';

enum StatementDatePreset {
  today,
  yesterday,
  thisWeek,
  thisMonth,
  lastMonth,
  last3Months,
  last6Months,
  thisFinancialYear,
  lastFinancialYear,
  allTime,
  custom,
}

enum StatementTxnFilter {
  all,
  udhar,
  jama,
  invoice,
  manual,
}

class StatementEntry {
  final KhataTransaction transaction;
  final int runningBalancePaise;

  const StatementEntry({
    required this.transaction,
    required this.runningBalancePaise,
  });
}

class AccountStatement {
  final Party party;
  final DateTimeRange range;
  final int openingBalancePaise;
  final int totalUdharPaise;
  final int totalJamaPaise;
  final int closingBalancePaise;
  final int currentBalancePaise;
  final List<StatementEntry> entries;

  const AccountStatement({
    required this.party,
    required this.range,
    required this.openingBalancePaise,
    required this.totalUdharPaise,
    required this.totalJamaPaise,
    required this.closingBalancePaise,
    required this.currentBalancePaise,
    required this.entries,
  });

  List<StatementEntry> filterEntries({
    String searchQuery = '',
    StatementTxnFilter filter = StatementTxnFilter.all,
    bool newestFirst = true,
  }) {
    final q = searchQuery.trim().toLowerCase();
    final filtered = entries.where((e) {
      final t = e.transaction;
      switch (filter) {
        case StatementTxnFilter.all:
          break;
        case StatementTxnFilter.udhar:
          if (t.type != TransactionType.udhar) return false;
          break;
        case StatementTxnFilter.jama:
          if (t.type != TransactionType.jama) return false;
          break;
        case StatementTxnFilter.invoice:
          if (t.entrySource != 'invoice_sale' &&
              t.entrySource != 'invoice_payment') {
            return false;
          }
          break;
        case StatementTxnFilter.manual:
          if (t.entrySource != 'manual') return false;
          break;
      }

      if (q.isNotEmpty) {
        final invMatch = (t.invoiceNumber ?? '').toLowerCase().contains(q);
        final noteMatch = (t.note ?? '').toLowerCase().contains(q);
        final srcMatch = t.entrySource.toLowerCase().contains(q);
        final amtMatch = (t.amountPaise / 100).toStringAsFixed(2).contains(q);
        if (!invMatch && !noteMatch && !srcMatch && !amtMatch) return false;
      }
      return true;
    }).toList();

    if (newestFirst) {
      return filtered.reversed.toList();
    }
    return filtered;
  }
}

class StatementCalculator {
  static DateTimeRange resolveDateRange(
    StatementDatePreset preset, {
    DateTime? now,
    DateTimeRange? customRange,
  }) {
    final ref = now ?? DateTime.now();
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59, 999);

    switch (preset) {
      case StatementDatePreset.today:
        return ReportCalculator.resolveDateRange(ReportDatePreset.today, now: ref);
      case StatementDatePreset.yesterday:
        return ReportCalculator.resolveDateRange(ReportDatePreset.yesterday, now: ref);
      case StatementDatePreset.thisWeek:
        return ReportCalculator.resolveDateRange(ReportDatePreset.thisWeek, now: ref);
      case StatementDatePreset.thisMonth:
        return ReportCalculator.resolveDateRange(ReportDatePreset.thisMonth, now: ref);
      case StatementDatePreset.lastMonth:
        return ReportCalculator.resolveDateRange(ReportDatePreset.lastMonth, now: ref);
      case StatementDatePreset.last3Months:
        final start = DateTime(ref.year, ref.month - 2, 1);
        return DateTimeRange(start: start, end: todayEnd);
      case StatementDatePreset.last6Months:
        final start = DateTime(ref.year, ref.month - 5, 1);
        return DateTimeRange(start: start, end: todayEnd);
      case StatementDatePreset.thisFinancialYear:
        return ReportCalculator.resolveDateRange(
            ReportDatePreset.thisFinancialYear,
            now: ref);
      case StatementDatePreset.lastFinancialYear:
        return ReportCalculator.resolveDateRange(
            ReportDatePreset.lastFinancialYear,
            now: ref);
      case StatementDatePreset.allTime:
        return DateTimeRange(start: DateTime(2000, 1, 1), end: todayEnd);
      case StatementDatePreset.custom:
        return ReportCalculator.resolveDateRange(
          ReportDatePreset.custom,
          now: ref,
          customRange: customRange,
        );
    }
  }

  static AccountStatement computeStatement({
    required Party party,
    required List<KhataTransaction> partyTransactions,
    required DateTimeRange range,
  }) {
    final sorted = List<KhataTransaction>.from(partyTransactions)
      ..sort((a, b) {
        final cmp = a.timestamp.compareTo(b.timestamp);
        if (cmp != 0) return cmp;
        return (a.id ?? 0).compareTo(b.id ?? 0);
      });

    int opening = party.openingBalancePaise;
    int totalUdhar = 0;
    int totalJama = 0;
    final List<StatementEntry> periodEntries = [];

    for (final t in sorted) {
      final delta =
          t.type == TransactionType.udhar ? t.amountPaise : -t.amountPaise;
      if (t.timestamp.isBefore(range.start)) {
        opening += delta;
      } else if (!t.timestamp.isAfter(range.end)) {
        if (t.type == TransactionType.udhar) {
          totalUdhar += t.amountPaise;
        } else {
          totalJama += t.amountPaise;
        }
        final running = opening + totalUdhar - totalJama;
        periodEntries.add(
          StatementEntry(transaction: t, runningBalancePaise: running),
        );
      }
    }

    final closing = opening + totalUdhar - totalJama;

    return AccountStatement(
      party: party,
      range: range,
      openingBalancePaise: opening,
      totalUdharPaise: totalUdhar,
      totalJamaPaise: totalJama,
      closingBalancePaise: closing,
      currentBalancePaise: party.currentBalancePaise,
      entries: periodEntries,
    );
  }
}
