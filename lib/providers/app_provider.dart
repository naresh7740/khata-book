import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/bill_number_helper.dart';
import '../data/database/database_helper.dart';
import '../data/models/billing_settings.dart';
import '../data/models/business_profile.dart';
import '../data/models/expense.dart';
import '../data/models/invoice.dart';
import '../data/models/invoice_payment.dart';
import '../data/models/khata_transaction.dart';
import '../data/models/party.dart';
import '../data/models/product.dart';
import '../data/models/stock_movement.dart';

class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  ThemeMode _themeMode = ThemeMode.system;
  Locale _locale = const Locale('en');
  bool _isLoggedIn = false;
  String? _loggedInPhone;
  BusinessProfile? _businessProfile;
  List<Party> _customers = [];
  List<Party> _suppliers = [];
  List<KhataTransaction> _allTransactions = [];
  List<Product> _products = [];
  List<Invoice> _invoices = [];
  List<Expense> _expenses = [];
  BillingSettings _billingSettings = const BillingSettings();
  bool _isLoading = false;

  ThemeMode get themeMode => _themeMode;
  Locale get locale => _locale;
  bool get isLoggedIn => _isLoggedIn;
  String? get loggedInPhone => _loggedInPhone;
  BusinessProfile? get businessProfile => _businessProfile;
  List<Party> get customers => _customers;
  List<Party> get suppliers => _suppliers;
  List<KhataTransaction> get allTransactions => _allTransactions;
  List<Product> get products => _products;
  List<Invoice> get invoices => _invoices;
  List<Expense> get expenses => _expenses;
  BillingSettings get billingSettings => _billingSettings;
  bool get isLoading => _isLoading;

  String get activeBillPrefix {
    if (!_billingSettings.useAutoPrefix &&
        _billingSettings.customPrefix.trim().isNotEmpty) {
      return _billingSettings.customPrefix.trim().toUpperCase();
    }
    return BillNumberHelper.generatePrefixFromBusinessName(
      _businessProfile?.businessName ?? '',
    );
  }

  /// Total receivable across all parties (positive balances = You Will Get)
  int get totalReceivablePaise {
    int sum = 0;
    for (final p in [..._customers, ..._suppliers]) {
      if (p.currentBalancePaise > 0) sum += p.currentBalancePaise;
    }
    return sum;
  }

  /// Total payable across all parties (negative balances = You Will Give)
  int get totalPayablePaise {
    int sum = 0;
    for (final p in [..._customers, ..._suppliers]) {
      if (p.currentBalancePaise < 0) sum += p.currentBalancePaise.abs();
    }
    return sum;
  }

  int get netBalancePaise => totalReceivablePaise - totalPayablePaise;

  int get todaySalesPaise {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _invoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            !i.invoiceDate.isBefore(todayStart))
        .fold<int>(0, (sum, i) => sum + i.totalPaise);
  }

  int get todayReceivedPaise {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _allTransactions
        .where((t) =>
            t.type == TransactionType.jama && !t.timestamp.isBefore(todayStart))
        .fold<int>(0, (sum, t) => sum + t.amountPaise);
  }

  int get totalOutstandingInvoicesPaise {
    return _invoices
        .where((i) => i.status == InvoiceStatus.finalized)
        .fold<int>(0, (sum, i) => sum + i.balanceDuePaise);
  }

  int get todayInvoiceCount {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _invoices
        .where((i) =>
            i.status == InvoiceStatus.finalized &&
            !i.invoiceDate.isBefore(todayStart))
        .length;
  }

  int get lowStockCount {
    return _products
        .where((p) =>
            !p.isArchived &&
            p.trackInventory &&
            p.lowStockAlert > 0 &&
            p.currentStock <= p.lowStockAlert)
        .length;
  }

  int get todayExpensesPaise {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _expenses
        .where((e) => !e.isVoided && !e.expenseDate.isBefore(todayStart))
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
  }

  int get thisMonthExpensesPaise {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    return _expenses
        .where((e) => !e.isVoided && !e.expenseDate.isBefore(monthStart))
        .fold<int>(0, (sum, e) => sum + e.amountPaise);
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString('theme_mode') ?? 'system';
    _themeMode = ThemeMode.values.firstWhere(
      (e) => e.name == themeStr,
      orElse: () => ThemeMode.system,
    );

    final langCode = prefs.getString('locale') ?? 'en';
    _locale = Locale(langCode);

    _isLoggedIn = prefs.getBool('dev_is_logged_in') ?? false;
    _loggedInPhone = prefs.getString('dev_logged_in_phone');

    final billingJson = prefs.getString('billing_settings');
    if (billingJson != null && billingJson.isNotEmpty) {
      try {
        _billingSettings = BillingSettings.fromMap(
          jsonDecode(billingJson) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    await refreshAll();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    _businessProfile = await _db.getBusinessProfile();
    _customers = await _db.getParties(type: PartyType.customer);
    _suppliers = await _db.getParties(type: PartyType.supplier);
    _allTransactions = await _db.getAllTransactions();
    _products = await _db.getProducts(includeArchived: true);
    _invoices = await _db.getInvoices();
    _expenses = await _db.getExpenses();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale', locale.languageCode);
    notifyListeners();
  }

  Future<void> devSignIn(String phone) async {
    _isLoggedIn = true;
    _loggedInPhone = phone;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dev_is_logged_in', true);
    await prefs.setString('dev_logged_in_phone', phone);
    await refreshAll();
    notifyListeners();
  }

  Future<void> signOut() async {
    _isLoggedIn = false;
    _loggedInPhone = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dev_is_logged_in', false);
    await prefs.remove('dev_logged_in_phone');
    notifyListeners();
  }

  Future<void> saveBusinessProfile(BusinessProfile profile) async {
    await _db.saveBusinessProfile(profile);
    _businessProfile = await _db.getBusinessProfile();
    notifyListeners();
  }

  Future<void> addParty(Party party) async {
    await _db.insertParty(party);
    await refreshAll();
  }

  Future<void> addTransaction(KhataTransaction txn) async {
    await _db.insertTransaction(txn);
    await refreshAll();
  }

  Future<List<KhataTransaction>> getPartyTransactions(int partyId) {
    return _db.getTransactionsForParty(partyId);
  }

  Future<Party?> getPartyById(int partyId) {
    return _db.getPartyById(partyId);
  }

  Future<void> addProduct(Product product) async {
    await _db.insertProduct(product);
    await refreshAll();
  }

  Future<void> updateProduct(Product product) async {
    await _db.updateProduct(product);
    await refreshAll();
  }

  Future<void> toggleProductArchived(int id, bool isArchived) async {
    await _db.setProductArchived(id, isArchived);
    await refreshAll();
  }

  Future<void> adjustProductStock({
    required int productId,
    required StockMovementType movementType,
    required double quantityDelta,
    String? reason,
  }) async {
    await _db.adjustProductStock(
      productId: productId,
      movementType: movementType,
      quantityDelta: quantityDelta,
      reason: reason,
    );
    await refreshAll();
  }

  Future<List<StockMovement>> getStockMovements(int productId) {
    return _db.getStockMovements(productId);
  }

  Future<Invoice?> getInvoiceById(int id) {
    return _db.getInvoiceById(id);
  }

  Future<void> updateBillingSettings(BillingSettings settings) async {
    _billingSettings = settings;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('billing_settings', jsonEncode(settings.toMap()));
    notifyListeners();
  }

  Future<String> getNextBillNumberPreview() {
    return _db.getNextBillNumberPreview(activeBillPrefix);
  }

  Future<String> generateNextInvoiceNumber() {
    return _db.getNextBillNumberPreview(activeBillPrefix);
  }

  Future<int> createInvoice(Invoice invoice) async {
    final id = await _db.insertInvoice(invoice, prefix: activeBillPrefix);
    await refreshAll();
    return id;
  }

  Future<void> updateDraftInvoice(Invoice invoice) async {
    await _db.updateDraftInvoice(invoice, prefix: activeBillPrefix);
    await refreshAll();
  }

  Future<void> recordInvoicePayment(
    int invoiceId,
    int additionalPaidPaise,
    PaymentMethod method, {
    DateTime? paymentDate,
    String? notes,
    String? clientPaymentId,
  }) async {
    await _db.recordInvoicePayment(
      invoiceId,
      additionalPaidPaise,
      method,
      paymentDate: paymentDate,
      notes: notes,
      clientPaymentId: clientPaymentId,
    );
    await refreshAll();
  }

  Future<List<InvoicePayment>> getInvoicePayments(int invoiceId) {
    return _db.getInvoicePayments(invoiceId);
  }

  Future<List<InvoicePayment>> getAllInvoicePayments() {
    return _db.getAllInvoicePayments();
  }

  Future<List<StockMovement>> getAllStockMovements() {
    return _db.getAllStockMovements();
  }

  Future<List<Invoice>> getUnlinkedFinalizedInvoices() {
    return _db.getUnlinkedFinalizedInvoices();
  }

  Future<void> linkHistoricalInvoiceToKhata(int invoiceId) async {
    await _db.linkHistoricalInvoiceToKhata(invoiceId);
    await refreshAll();
  }

  Future<int> addExpense(Expense expense) async {
    final id = await _db.insertExpense(expense);
    await refreshAll();
    return id;
  }

  Future<void> recordExpensePayment({
    required int expenseId,
    required int amountPaise,
    required PaymentMethod method,
    DateTime? paymentDate,
    String? referenceNumber,
    String? notes,
    String? clientPaymentId,
  }) async {
    await _db.recordExpensePayment(
      expenseId: expenseId,
      amountPaise: amountPaise,
      method: method,
      paymentDate: paymentDate,
      referenceNumber: referenceNumber,
      notes: notes,
      clientPaymentId: clientPaymentId,
    );
    await refreshAll();
  }

  Future<void> voidExpense(int expenseId) async {
    await _db.voidExpense(expenseId);
    await refreshAll();
  }

  Future<List<ExpensePayment>> getExpensePayments(int expenseId) {
    return _db.getExpensePayments(expenseId);
  }

  Future<List<String>> getCustomExpenseCategories() {
    return _db.getCustomExpenseCategories();
  }

  Future<void> addExpenseCategory(String name) {
    return _db.insertExpenseCategory(name);
  }

  Future<String> exportAndShareBackup() async {
    final jsonStr = await _db.exportToJson();
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/bizkhata_backup_$timestamp.json');
    await file.writeAsString(jsonStr);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'BizKhata Local Backup',
    );
    return file.path;
  }
}
