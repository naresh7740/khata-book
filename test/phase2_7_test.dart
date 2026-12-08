import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bizkhata/core/utils/report_calculator.dart';
import 'package:bizkhata/data/models/expense.dart';
import 'package:bizkhata/data/models/invoice.dart';

void main() {
  test('Expense and ExpensePayment serialize and compute status accurately', () {
    final exp = Expense(
      id: 1,
      clientExpenseId: 'exp_1',
      title: 'Shop Rent',
      category: 'Shop Rent',
      amountPaise: 1500000,
      paidPaise: 500000,
      paymentMethod: PaymentMethod.bank,
      expenseDate: DateTime(2026, 12, 8),
    );
    expect(exp.pendingPaise, 1000000);
    expect(exp.status, ExpenseStatus.partial);

    final restored = Expense.fromMap(exp.toMap());
    expect(restored.amountPaise, 1500000);
    expect(restored.paidPaise, 500000);

    final pay = ExpensePayment(
      id: 1,
      clientPaymentId: 'ep_1',
      expenseId: 1,
      amountPaise: 500000,
      paymentMethod: PaymentMethod.bank,
      paymentDate: DateTime(2026, 12, 8),
    );
    final payRestored = ExpensePayment.fromMap(pay.toMap());
    expect(payRestored.amountPaise, 500000);
    expect(payRestored.expenseId, 1);
  });

  test('ProfitLossSummary calculates positive and negative net profit', () {
    final range = DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31, 23, 59, 59),
    );

    final invoices = [
      Invoice(
        clientInvoiceId: 'i1',
        invoiceNumber: 'MGS001',
        customerId: 1,
        customerName: 'A',
        invoiceDate: DateTime(2026, 12, 5),
        status: InvoiceStatus.finalized,
        subtotalPaise: 15000000, // Rs. 1,50,000
        totalPaise: 15000000,
        items: [
          InvoiceItem(
            productId: 1,
            productName: 'Item 1',
            unit: 'pcs',
            quantity: 100,
            unitPricePaise: 150000,
            purchasePricePaise: 100000, // COGS = Rs. 1,00,000
          ),
        ],
      ),
    ];

    final expenses = [
      Expense(
        clientExpenseId: 'e1',
        title: 'Rent',
        category: 'Shop Rent',
        amountPaise: 2100000, // Rs. 21,000
        paidPaise: 0, // Unpaid still recognized on expenseDate
        expenseDate: DateTime(2026, 12, 6),
      ),
      Expense(
        clientExpenseId: 'e2',
        title: 'Voided',
        category: 'Other Expenses',
        amountPaise: 500000,
        isVoided: true,
        expenseDate: DateTime(2026, 12, 7),
      ),
    ];

    final pl = ReportCalculator.computeProfitLoss(
      allInvoices: invoices,
      expenses: expenses,
      range: range,
    );
    expect(pl.hasCompleteCost, true);
    expect(pl.grossProfitPaise, 5000000); // Rs. 50,000
    expect(pl.operatingExpensesPaise, 2100000); // Rs. 21,000
    expect(pl.estimatedNetProfitPaise, 2900000); // Rs. 29,000
    expect(pl.netMarginPercent!.toStringAsFixed(2), '19.33');

    // Negative profit (loss) when expenses exceed gross profit
    final highExpenses = [
      ...expenses,
      Expense(
        clientExpenseId: 'e3',
        title: 'Big Repair',
        category: 'Maintenance',
        amountPaise: 4000000,
        expenseDate: DateTime(2026, 12, 8),
      ),
    ];
    final lossPl = ReportCalculator.computeProfitLoss(
      allInvoices: invoices,
      expenses: highExpenses,
      range: range,
    );
    expect(lossPl.estimatedNetProfitPaise, -1100000);
  });
}
