import 'invoice.dart';

enum ExpenseStatus { unpaid, partial, paid }

class Expense {
  final int? id;
  final String clientExpenseId;
  final String title;
  final String category;
  final int amountPaise;
  final int paidPaise;
  final PaymentMethod paymentMethod;
  final DateTime expenseDate;
  final String? referenceNumber;
  final String? notes;
  final String? attachmentPath;
  final bool isVoided;
  final DateTime createdAt;
  final DateTime updatedAt;

  Expense({
    this.id,
    required this.clientExpenseId,
    required this.title,
    required this.category,
    required this.amountPaise,
    this.paidPaise = 0,
    this.paymentMethod = PaymentMethod.cash,
    DateTime? expenseDate,
    this.referenceNumber,
    this.notes,
    this.attachmentPath,
    this.isVoided = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : expenseDate = expenseDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get pendingPaise {
    final p = amountPaise - paidPaise;
    return p < 0 ? 0 : p;
  }

  ExpenseStatus get status {
    if (paidPaise <= 0) return ExpenseStatus.unpaid;
    if (paidPaise >= amountPaise) return ExpenseStatus.paid;
    return ExpenseStatus.partial;
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'client_expense_id': clientExpenseId,
      'title': title,
      'category': category,
      'amount_paise': amountPaise,
      'paid_paise': paidPaise,
      'payment_method': paymentMethod.name,
      'expense_date': expenseDate.millisecondsSinceEpoch,
      'reference_number': referenceNumber,
      'notes': notes,
      'attachment_path': attachmentPath,
      'is_voided': isVoided ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      clientExpenseId: map['client_expense_id'] as String,
      title: map['title'] as String,
      category: map['category'] as String,
      amountPaise: map['amount_paise'] as int,
      paidPaise: (map['paid_paise'] as int?) ?? 0,
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == map['payment_method'],
        orElse: () => PaymentMethod.cash,
      ),
      expenseDate:
          DateTime.fromMillisecondsSinceEpoch(map['expense_date'] as int),
      referenceNumber: map['reference_number'] as String?,
      notes: map['notes'] as String?,
      attachmentPath: map['attachment_path'] as String?,
      isVoided: (map['is_voided'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }
}

class ExpensePayment {
  final int? id;
  final String clientPaymentId;
  final int expenseId;
  final int amountPaise;
  final PaymentMethod paymentMethod;
  final DateTime paymentDate;
  final String? referenceNumber;
  final String? notes;
  final DateTime createdAt;

  ExpensePayment({
    this.id,
    required this.clientPaymentId,
    required this.expenseId,
    required this.amountPaise,
    this.paymentMethod = PaymentMethod.cash,
    DateTime? paymentDate,
    this.referenceNumber,
    this.notes,
    DateTime? createdAt,
  })  : paymentDate = paymentDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'client_payment_id': clientPaymentId,
      'expense_id': expenseId,
      'amount_paise': amountPaise,
      'payment_method': paymentMethod.name,
      'payment_date': paymentDate.millisecondsSinceEpoch,
      'reference_number': referenceNumber,
      'notes': notes,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory ExpensePayment.fromMap(Map<String, dynamic> map) {
    return ExpensePayment(
      id: map['id'] as int?,
      clientPaymentId: map['client_payment_id'] as String,
      expenseId: map['expense_id'] as int,
      amountPaise: map['amount_paise'] as int,
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name == map['payment_method'],
        orElse: () => PaymentMethod.cash,
      ),
      paymentDate:
          DateTime.fromMillisecondsSinceEpoch(map['payment_date'] as int),
      referenceNumber: map['reference_number'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
