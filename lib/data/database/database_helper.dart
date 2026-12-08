import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/utils/bill_number_helper.dart';
import '../models/business_profile.dart';
import '../models/expense.dart';
import '../models/invoice.dart';
import '../models/invoice_payment.dart';
import '../models/khata_transaction.dart';
import '../models/party.dart';
import '../models/product.dart';
import '../models/purchase.dart';
import '../models/returns.dart';
import '../models/stock_movement.dart';

class DuplicateTransactionException implements Exception {
  final String message;
  DuplicateTransactionException([this.message = 'Duplicate transaction prevented.']);
  @override
  String toString() => message;
}

class DuplicateInvoiceException implements Exception {
  final String message;
  DuplicateInvoiceException([this.message = 'Duplicate invoice prevented.']);
  @override
  String toString() => message;
}

class InsufficientStockException implements Exception {
  final String productName;
  final double available;
  final double requested;
  InsufficientStockException(
    this.productName, {
    required this.available,
    required this.requested,
  });
  @override
  String toString() =>
      'Insufficient stock for $productName (available: $available, requested: $requested).';
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'bizkhata.db');
    return openDatabase(
      path,
      version: 9,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE business_profile (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        business_name TEXT NOT NULL,
        owner_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        gstin TEXT,
        address TEXT,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE parties (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK(type IN ('customer', 'supplier')),
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT,
        opening_balance_paise INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_txn_id TEXT NOT NULL UNIQUE,
        party_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('udhar', 'jama')),
        amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
        note TEXT,
        timestamp INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        invoice_id INTEGER,
        invoice_number TEXT,
        entry_source TEXT NOT NULL DEFAULT 'manual',
        payment_method TEXT,
        FOREIGN KEY (party_id) REFERENCES parties (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_transactions_party_id ON transactions (party_id)');
    await db.execute(
        'CREATE INDEX idx_transactions_timestamp ON transactions (timestamp DESC)');

    await _createProductsTable(db);
    await _createInvoicesTables(db);
    await _createInvoiceCountersTable(db);
    await _createStockMovementsTable(db);
    await _createInvoicePaymentsTable(db);
    await _createExpenseTables(db);
    await _createV9Tables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createProductsTable(db);
    }
    if (oldVersion < 3) {
      await _createInvoicesTables(db);
    }
    if (oldVersion < 4) {
      await _createInvoiceCountersTable(db);
    }
    if (oldVersion < 5) {
      await _migrateToV5(db);
    }
    if (oldVersion < 6) {
      await _migrateToV6(db);
    }
    if (oldVersion < 7) {
      await _migrateToV7(db);
    }
    if (oldVersion < 8) {
      await _createExpenseTables(db);
    }
    if (oldVersion < 9) {
      await _createV9Tables(db);
    }
  }

  Future<void> _createInvoicePaymentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS invoice_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_payment_id TEXT NOT NULL UNIQUE,
        invoice_id INTEGER NOT NULL,
        customer_id INTEGER NOT NULL,
        amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
        payment_method TEXT NOT NULL,
        payment_date INTEGER NOT NULL,
        notes TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE,
        FOREIGN KEY (customer_id) REFERENCES parties (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_invoice_payments_invoice ON invoice_payments (invoice_id, payment_date DESC)');
  }

  Future<void> _migrateToV6(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(transactions)');
    final existingNames = cols.map((c) => c['name'] as String).toSet();
    if (!existingNames.contains('invoice_id')) {
      await db.execute('ALTER TABLE transactions ADD COLUMN invoice_id INTEGER');
    }
    if (!existingNames.contains('invoice_number')) {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN invoice_number TEXT');
    }
    if (!existingNames.contains('entry_source')) {
      await db.execute(
          "ALTER TABLE transactions ADD COLUMN entry_source TEXT NOT NULL DEFAULT 'manual'");
    }
    if (!existingNames.contains('payment_method')) {
      await db.execute(
          'ALTER TABLE transactions ADD COLUMN payment_method TEXT');
    }
    await _createInvoicePaymentsTable(db);
  }

  Future<void> _migrateToV7(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(invoice_items)');
    final existingNames = cols.map((c) => c['name'] as String).toSet();
    if (!existingNames.contains('purchase_price_paise')) {
      await db.execute(
          'ALTER TABLE invoice_items ADD COLUMN purchase_price_paise INTEGER');
    }
  }

  Future<void> _createExpenseTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expense_categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_expense_id TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
        paid_paise INTEGER NOT NULL DEFAULT 0 CHECK(paid_paise >= 0),
        payment_method TEXT NOT NULL,
        expense_date INTEGER NOT NULL,
        reference_number TEXT,
        notes TEXT,
        attachment_path TEXT,
        is_voided INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expense_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_payment_id TEXT NOT NULL UNIQUE,
        expense_id INTEGER NOT NULL,
        amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
        payment_method TEXT NOT NULL,
        payment_date INTEGER NOT NULL,
        reference_number TEXT,
        notes TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (expense_id) REFERENCES expenses (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses (expense_date DESC)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses (category)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_expense_payments_exp ON expense_payments (expense_id, payment_date DESC)');
  }

  Future<void> _createV9Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_purchase_id TEXT NOT NULL UNIQUE,
        purchase_number TEXT NOT NULL UNIQUE,
        supplier_invoice_number TEXT,
        supplier_id INTEGER NOT NULL,
        supplier_name TEXT NOT NULL,
        purchase_date INTEGER NOT NULL,
        status TEXT NOT NULL CHECK(status IN ('draft', 'finalized')),
        subtotal_paise INTEGER NOT NULL CHECK(subtotal_paise >= 0),
        discount_paise INTEGER NOT NULL DEFAULT 0,
        tax_paise INTEGER NOT NULL DEFAULT 0,
        extra_charges_paise INTEGER NOT NULL DEFAULT 0,
        total_paise INTEGER NOT NULL CHECK(total_paise >= 0),
        paid_paise INTEGER NOT NULL DEFAULT 0,
        payment_method TEXT NOT NULL,
        notes TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        unit TEXT NOT NULL,
        quantity REAL NOT NULL CHECK(quantity > 0),
        unit_cost_paise INTEGER NOT NULL CHECK(unit_cost_paise >= 0),
        discount_paise INTEGER NOT NULL DEFAULT 0,
        tax_paise INTEGER NOT NULL DEFAULT 0,
        line_total_paise INTEGER NOT NULL CHECK(line_total_paise >= 0),
        FOREIGN KEY (purchase_id) REFERENCES purchases (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales_returns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_return_id TEXT NOT NULL UNIQUE,
        credit_note_number TEXT NOT NULL UNIQUE,
        invoice_id INTEGER NOT NULL,
        invoice_number TEXT NOT NULL,
        customer_id INTEGER NOT NULL,
        customer_name TEXT NOT NULL,
        total_refund_paise INTEGER NOT NULL CHECK(total_refund_paise >= 0),
        is_damaged INTEGER NOT NULL DEFAULT 0,
        reason TEXT,
        return_date INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_returns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_return_id TEXT NOT NULL UNIQUE,
        debit_note_number TEXT NOT NULL UNIQUE,
        purchase_id INTEGER NOT NULL,
        purchase_number TEXT NOT NULL,
        supplier_id INTEGER NOT NULL,
        supplier_name TEXT NOT NULL,
        total_amount_paise INTEGER NOT NULL CHECK(total_amount_paise >= 0),
        reason TEXT,
        return_date INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createProductsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sku TEXT,
        category TEXT NOT NULL,
        unit TEXT NOT NULL,
        purchase_price_paise INTEGER NOT NULL CHECK(purchase_price_paise >= 0),
        selling_price_paise INTEGER NOT NULL CHECK(selling_price_paise >= 0),
        is_archived INTEGER NOT NULL DEFAULT 0,
        opening_stock REAL NOT NULL DEFAULT 0,
        current_stock REAL NOT NULL DEFAULT 0,
        low_stock_alert REAL NOT NULL DEFAULT 0,
        track_inventory INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_products_name ON products (name COLLATE NOCASE)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_products_category ON products (category)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_products_archived ON products (is_archived)');
  }

  Future<void> _createInvoicesTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_invoice_id TEXT NOT NULL UNIQUE,
        invoice_number TEXT NOT NULL UNIQUE,
        customer_id INTEGER NOT NULL,
        customer_name TEXT NOT NULL,
        invoice_date INTEGER NOT NULL,
        status TEXT NOT NULL CHECK(status IN ('draft', 'finalized')),
        subtotal_paise INTEGER NOT NULL CHECK(subtotal_paise >= 0),
        discount_paise INTEGER NOT NULL DEFAULT 0 CHECK(discount_paise >= 0),
        total_paise INTEGER NOT NULL CHECK(total_paise >= 0),
        paid_paise INTEGER NOT NULL DEFAULT 0 CHECK(paid_paise >= 0),
        payment_method TEXT NOT NULL,
        notes TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS invoice_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        unit TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK(quantity > 0),
        unit_price_paise INTEGER NOT NULL CHECK(unit_price_paise >= 0),
        purchase_price_paise INTEGER,
        discount_paise INTEGER NOT NULL DEFAULT 0 CHECK(discount_paise >= 0),
        line_total_paise INTEGER NOT NULL CHECK(line_total_paise >= 0),
        FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_invoices_date ON invoices (invoice_date DESC)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_invoices_customer ON invoices (customer_id)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_invoice_items_invoice_id ON invoice_items (invoice_id)');
  }

  Future<void> _createInvoiceCountersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS invoice_counters (
        prefix TEXT PRIMARY KEY,
        last_sequence INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createStockMovementsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock_movements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        movement_type TEXT NOT NULL,
        previous_qty REAL NOT NULL,
        quantity_delta REAL NOT NULL,
        remaining_qty REAL NOT NULL,
        invoice_id INTEGER,
        invoice_number TEXT,
        reason TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_stock_movements_product ON stock_movements (product_id, created_at DESC)');
  }

  Future<void> _migrateToV5(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(products)');
    final existingNames = cols.map((c) => c['name'] as String).toSet();
    if (!existingNames.contains('opening_stock')) {
      await db.execute(
          'ALTER TABLE products ADD COLUMN opening_stock REAL NOT NULL DEFAULT 0');
    }
    if (!existingNames.contains('current_stock')) {
      await db.execute(
          'ALTER TABLE products ADD COLUMN current_stock REAL NOT NULL DEFAULT 0');
    }
    if (!existingNames.contains('low_stock_alert')) {
      await db.execute(
          'ALTER TABLE products ADD COLUMN low_stock_alert REAL NOT NULL DEFAULT 0');
    }
    if (!existingNames.contains('track_inventory')) {
      await db.execute(
          'ALTER TABLE products ADD COLUMN track_inventory INTEGER NOT NULL DEFAULT 1');
    }
    await _createStockMovementsTable(db);
  }

  // --- Business Profile ---
  Future<BusinessProfile?> getBusinessProfile() async {
    final db = await database;
    final rows = await db.query('business_profile', limit: 1);
    if (rows.isEmpty) return null;
    return BusinessProfile.fromMap(rows.first);
  }

  Future<int> saveBusinessProfile(BusinessProfile profile) async {
    final db = await database;
    final existing = await getBusinessProfile();
    if (existing == null) {
      return db.insert('business_profile', profile.toMap());
    } else {
      return db.update(
        'business_profile',
        profile.toMap()..['id'] = existing.id,
        where: 'id = ?',
        whereArgs: [existing.id],
      );
    }
  }

  // --- Parties (Customers & Suppliers) ---
  Future<int> insertParty(Party party) async {
    final db = await database;
    return db.insert('parties', party.toMap());
  }

  Future<List<Party>> getParties({PartyType? type}) async {
    final db = await database;
    final whereClause = type != null ? 'WHERE p.type = ?' : '';
    final args = type != null ? [type.name] : [];

    final rows = await db.rawQuery('''
      SELECT 
        p.*,
        (p.opening_balance_paise + COALESCE(SUM(
          CASE 
            WHEN t.type = 'udhar' THEN t.amount_paise
            WHEN t.type = 'jama' THEN -t.amount_paise
            ELSE 0
          END
        ), 0)) AS computed_balance_paise
      FROM parties p
      LEFT JOIN transactions t ON p.id = t.party_id
      $whereClause
      GROUP BY p.id
      ORDER BY p.name COLLATE NOCASE ASC
    ''', args);

    return rows
        .map((r) => Party.fromMap(
              r,
              computedBalancePaise: (r['computed_balance_paise'] as int?) ?? 0,
            ))
        .toList();
  }

  Future<Party?> getPartyById(int id) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        p.*,
        (p.opening_balance_paise + COALESCE(SUM(
          CASE 
            WHEN t.type = 'udhar' THEN t.amount_paise
            WHEN t.type = 'jama' THEN -t.amount_paise
            ELSE 0
          END
        ), 0)) AS computed_balance_paise
      FROM parties p
      LEFT JOIN transactions t ON p.id = t.party_id
      WHERE p.id = ?
      GROUP BY p.id
    ''', [id]);

    if (rows.isEmpty) return null;
    final r = rows.first;
    return Party.fromMap(
      r,
      computedBalancePaise: (r['computed_balance_paise'] as int?) ?? 0,
    );
  }

  Future<int> deleteParty(int id) async {
    final db = await database;
    return db.delete('parties', where: 'id = ?', whereArgs: [id]);
  }

  // --- Transactions ---
  Future<int> insertTransaction(KhataTransaction txn) async {
    if (txn.amountPaise <= 0) {
      throw ArgumentError('Transaction amount must be greater than 0 paise.');
    }
    final db = await database;
    try {
      return await db.insert(
        'transactions',
        txn.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw DuplicateTransactionException();
      }
      rethrow;
    }
  }

  Future<List<KhataTransaction>> getTransactionsForParty(int partyId) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: 'party_id = ?',
      whereArgs: [partyId],
      orderBy: 'timestamp DESC, id DESC',
    );
    return rows.map(KhataTransaction.fromMap).toList();
  }

  Future<List<KhataTransaction>> getAllTransactions({int limit = 200}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.*, p.name AS party_name
      FROM transactions t
      INNER JOIN parties p ON t.party_id = p.id
      ORDER BY t.timestamp DESC, t.id DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(KhataTransaction.fromMap).toList();
  }

  // --- Products ---
  Future<int> insertProduct(Product product) async {
    if (product.purchasePricePaise < 0 || product.sellingPricePaise < 0) {
      throw ArgumentError('Product prices cannot be negative.');
    }
    final db = await database;
    return db.insert('products', product.toMap());
  }

  Future<int> updateProduct(Product product) async {
    if (product.id == null) {
      throw ArgumentError('Product ID is required for update.');
    }
    if (product.purchasePricePaise < 0 || product.sellingPricePaise < 0) {
      throw ArgumentError('Product prices cannot be negative.');
    }
    final db = await database;
    return db.update(
      'products',
      product.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> setProductArchived(int id, bool isArchived) async {
    final db = await database;
    return db.update(
      'products',
      {
        'is_archived': isArchived ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Product>> getProducts({bool includeArchived = false}) async {
    final db = await database;
    final rows = await db.query(
      'products',
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'is_archived ASC, name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  // --- Invoices (Basic Non-GST Billing) ---
  Future<int> _getMaxExistingSequenceForPrefix(
    DatabaseExecutor db,
    String effectivePrefix,
  ) async {
    final rows = await db.query(
      'invoices',
      columns: ['invoice_number'],
      where: 'invoice_number LIKE ?',
      whereArgs: ['$effectivePrefix%'],
    );
    int maxSeq = 0;
    final regex = RegExp('^${RegExp.escape(effectivePrefix)}(\\d+)\$');
    for (final row in rows) {
      final numStr = row['invoice_number'] as String;
      final match = regex.firstMatch(numStr);
      if (match != null) {
        final parsed = int.tryParse(match.group(1)!) ?? 0;
        if (parsed > maxSeq) maxSeq = parsed;
      }
    }
    return maxSeq;
  }

  Future<String> getNextBillNumberPreview(String prefix) async {
    final db = await database;
    final cleanPrefix = prefix.trim().toUpperCase();
    final effectivePrefix = cleanPrefix.isEmpty ? 'INV' : cleanPrefix;
    final rows = await db.query(
      'invoice_counters',
      columns: ['last_sequence'],
      where: 'prefix = ?',
      whereArgs: [effectivePrefix],
    );
    final counterSeq = rows.isEmpty ? 0 : (rows.first['last_sequence'] as int);
    final existingMax =
        await _getMaxExistingSequenceForPrefix(db, effectivePrefix);
    final effectiveLast = counterSeq > existingMax ? counterSeq : existingMax;
    return BillNumberHelper.formatBillNumber(effectivePrefix, effectiveLast + 1);
  }

  Future<String> _allocateNextBillNumberTxn(
    Transaction txn,
    String prefix,
  ) async {
    final cleanPrefix = prefix.trim().toUpperCase();
    final effectivePrefix = cleanPrefix.isEmpty ? 'INV' : cleanPrefix;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    await txn.rawInsert(
      'INSERT OR IGNORE INTO invoice_counters (prefix, last_sequence, updated_at) VALUES (?, 0, ?)',
      [effectivePrefix, nowMs],
    );
    final counterRows = await txn.query(
      'invoice_counters',
      columns: ['last_sequence'],
      where: 'prefix = ?',
      whereArgs: [effectivePrefix],
    );
    final counterSeq =
        counterRows.isEmpty ? 0 : (counterRows.first['last_sequence'] as int);
    final existingMax =
        await _getMaxExistingSequenceForPrefix(txn, effectivePrefix);
    final baseSeq = counterSeq > existingMax ? counterSeq : existingMax;
    final nextSeq = baseSeq + 1;

    await txn.rawUpdate(
      'UPDATE invoice_counters SET last_sequence = ?, updated_at = ? WHERE prefix = ?',
      [nextSeq, nowMs, effectivePrefix],
    );
    return BillNumberHelper.formatBillNumber(effectivePrefix, nextSeq);
  }

  Future<String> generateNextInvoiceNumber() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT MAX(id) AS max_id FROM invoices');
    final maxId = (rows.first['max_id'] as int?) ?? 0;
    return 'INV-${(maxId + 1).toString().padLeft(4, '0')}';
  }

  Future<void> _deductStockForInvoiceTxn(
    Transaction txn,
    int invoiceId,
    String billNumber,
    List<InvoiceItem> items,
  ) async {
    // Combine quantities when the same product appears in multiple rows
    final Map<int, double> requestedByProduct = {};
    for (final item in items) {
      final pid = item.productId;
      if (pid != null) {
        requestedByProduct[pid] = (requestedByProduct[pid] ?? 0.0) + item.quantity;
      }
    }
    if (requestedByProduct.isEmpty) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final entry in requestedByProduct.entries) {
      final pid = entry.key;
      final requestedQty = entry.value;
      final rows = await txn.query(
        'products',
        columns: ['name', 'current_stock', 'track_inventory'],
        where: 'id = ?',
        whereArgs: [pid],
      );
      if (rows.isEmpty) continue;
      final track = (rows.first['track_inventory'] as int? ?? 1) == 1;
      if (!track) continue;

      final prodName = rows.first['name'] as String;
      final prevStock = (rows.first['current_stock'] as num?)?.toDouble() ?? 0.0;
      if (prevStock + 1e-9 < requestedQty) {
        throw InsufficientStockException(
          prodName,
          available: prevStock,
          requested: requestedQty,
        );
      }

      final remaining = double.parse((prevStock - requestedQty).toStringAsFixed(4));
      await txn.update(
        'products',
        {'current_stock': remaining, 'updated_at': nowMs},
        where: 'id = ?',
        whereArgs: [pid],
      );
      await txn.insert('stock_movements', {
        'product_id': pid,
        'movement_type': StockMovementType.sale.name,
        'previous_qty': prevStock,
        'quantity_delta': -requestedQty,
        'remaining_qty': remaining,
        'invoice_id': invoiceId,
        'invoice_number': billNumber,
        'reason': 'Invoice $billNumber',
        'created_at': nowMs,
      });
    }
  }

  Future<void> _linkFinalizedInvoiceToKhataTxn(
    Transaction txn,
    int invoiceId,
    Invoice invoice,
    String billNumber,
  ) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final txnMs = invoice.invoiceDate.millisecondsSinceEpoch;

    if (invoice.totalPaise > 0) {
      await txn.insert(
        'transactions',
        {
          'client_txn_id': 'inv_sale_${invoice.clientInvoiceId}',
          'party_id': invoice.customerId,
          'type': TransactionType.udhar.name,
          'amount_paise': invoice.totalPaise,
          'note': 'Invoice $billNumber',
          'timestamp': txnMs,
          'created_at': nowMs,
          'invoice_id': invoiceId,
          'invoice_number': billNumber,
          'entry_source': 'invoice_sale',
          'payment_method': invoice.paymentMethod.name,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    if (invoice.paidPaise > 0) {
      await txn.insert(
        'invoice_payments',
        {
          'client_payment_id': 'pay_init_${invoice.clientInvoiceId}',
          'invoice_id': invoiceId,
          'customer_id': invoice.customerId,
          'amount_paise': invoice.paidPaise,
          'payment_method': invoice.paymentMethod.name,
          'payment_date': txnMs,
          'notes': 'Initial payment for $billNumber',
          'created_at': nowMs,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

      await txn.insert(
        'transactions',
        {
          'client_txn_id': 'inv_pay_${invoice.clientInvoiceId}',
          'party_id': invoice.customerId,
          'type': TransactionType.jama.name,
          'amount_paise': invoice.paidPaise,
          'note': 'Payment for $billNumber (${invoice.paymentMethod.name})',
          'timestamp': txnMs,
          'created_at': nowMs,
          'invoice_id': invoiceId,
          'invoice_number': billNumber,
          'entry_source': 'invoice_payment',
          'payment_method': invoice.paymentMethod.name,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<int> insertInvoice(Invoice invoice, {String prefix = 'INV'}) async {
    if (invoice.items.isEmpty) {
      throw ArgumentError('Invoice must have at least one item.');
    }
    if (invoice.paidPaise < 0 || invoice.paidPaise > invoice.totalPaise) {
      throw ArgumentError('Paid amount cannot be negative or exceed total.');
    }
    final db = await database;
    try {
      return await db.transaction((txn) async {
        // Idempotency check: if this clientInvoiceId was already committed,
        // return the existing invoice ID without creating a duplicate or deducting stock again.
        final existing = await txn.query(
          'invoices',
          columns: ['id'],
          where: 'client_invoice_id = ?',
          whereArgs: [invoice.clientInvoiceId],
        );
        if (existing.isNotEmpty) {
          return existing.first['id'] as int;
        }

        String billNumber = invoice.invoiceNumber;
        if (invoice.status == InvoiceStatus.finalized) {
          // Always allocate a fresh atomic bill number when finalizing
          billNumber = await _allocateNextBillNumberTxn(txn, prefix);
        } else {
          if (billNumber.isEmpty) {
            billNumber = 'DRAFT-${DateTime.now().microsecondsSinceEpoch}';
          }
        }

        final toInsert = invoice.copyWith(invoiceNumber: billNumber);
        final invoiceId = await txn.insert(
          'invoices',
          toInsert.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
        for (final item in toInsert.items) {
          await txn.insert(
            'invoice_items',
            item.copyWith(invoiceId: invoiceId).toMap(),
          );
        }
        if (invoice.status == InvoiceStatus.finalized) {
          await _deductStockForInvoiceTxn(
            txn,
            invoiceId,
            billNumber,
            toInsert.items,
          );
          await _linkFinalizedInvoiceToKhataTxn(
            txn,
            invoiceId,
            toInsert,
            billNumber,
          );
        }
        return invoiceId;
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw DuplicateInvoiceException(
          'Invoice number or submission conflict: ${e.toString()}',
        );
      }
      rethrow;
    }
  }

  Future<void> updateDraftInvoice(
    Invoice invoice, {
    String prefix = 'INV',
  }) async {
    if (invoice.id == null) {
      throw ArgumentError('Invoice ID is required.');
    }
    if (invoice.items.isEmpty) {
      throw ArgumentError('Invoice must have at least one item.');
    }
    if (invoice.paidPaise < 0 || invoice.paidPaise > invoice.totalPaise) {
      throw ArgumentError('Paid amount cannot be negative or exceed total.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        'invoices',
        columns: ['status', 'invoice_number'],
        where: 'id = ?',
        whereArgs: [invoice.id],
      );
      if (existing.isEmpty) {
        throw StateError('Invoice not found.');
      }
      if (existing.first['status'] == InvoiceStatus.finalized.name) {
        throw StateError('Finalized invoices cannot be modified.');
      }

      String billNumber = invoice.invoiceNumber;
      if (invoice.status == InvoiceStatus.finalized) {
        billNumber = await _allocateNextBillNumberTxn(txn, prefix);
      }

      final toUpdate = invoice.copyWith(
        invoiceNumber: billNumber,
        updatedAt: DateTime.now(),
      );
      await txn.update(
        'invoices',
        toUpdate.toMap(),
        where: 'id = ?',
        whereArgs: [invoice.id],
      );
      await txn.delete(
        'invoice_items',
        where: 'invoice_id = ?',
        whereArgs: [invoice.id],
      );
      for (final item in toUpdate.items) {
        await txn.insert(
          'invoice_items',
          item.copyWith(invoiceId: invoice.id).toMap(),
        );
      }
      if (invoice.status == InvoiceStatus.finalized) {
        await _deductStockForInvoiceTxn(
          txn,
          invoice.id!,
          billNumber,
          toUpdate.items,
        );
        await _linkFinalizedInvoiceToKhataTxn(
          txn,
          invoice.id!,
          toUpdate,
          billNumber,
        );
      }
    });
  }

  Future<void> recordInvoicePayment(
    int invoiceId,
    int additionalPaidPaise,
    PaymentMethod method, {
    DateTime? paymentDate,
    String? notes,
    String? clientPaymentId,
  }) async {
    if (additionalPaidPaise <= 0) {
      throw ArgumentError('Payment amount must be greater than 0.');
    }
    final db = await database;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final payDateMs = (paymentDate ?? DateTime.now()).millisecondsSinceEpoch;
    final payRef = clientPaymentId ?? 'pay_${invoiceId}_$nowMs';

    await db.transaction((txn) async {
      final existingPay = await txn.query(
        'invoice_payments',
        columns: ['id'],
        where: 'client_payment_id = ?',
        whereArgs: [payRef],
      );
      if (existingPay.isNotEmpty) return;

      final rows = await txn.query(
        'invoices',
        where: 'id = ?',
        whereArgs: [invoiceId],
      );
      if (rows.isEmpty) throw StateError('Invoice not found.');
      final currentPaid = (rows.first['paid_paise'] as int?) ?? 0;
      final total = rows.first['total_paise'] as int;
      final customerId = rows.first['customer_id'] as int;
      final billNumber = rows.first['invoice_number'] as String;
      final newPaid = currentPaid + additionalPaidPaise;
      if (newPaid > total) {
        throw ArgumentError('Payment exceeds remaining balance due.');
      }

      await txn.update(
        'invoices',
        {
          'paid_paise': newPaid,
          'payment_method': method.name,
          'updated_at': nowMs,
        },
        where: 'id = ?',
        whereArgs: [invoiceId],
      );

      await txn.insert('invoice_payments', {
        'client_payment_id': payRef,
        'invoice_id': invoiceId,
        'customer_id': customerId,
        'amount_paise': additionalPaidPaise,
        'payment_method': method.name,
        'payment_date': payDateMs,
        'notes': notes,
        'created_at': nowMs,
      });

      await txn.insert('transactions', {
        'client_txn_id': 'txn_$payRef',
        'party_id': customerId,
        'type': TransactionType.jama.name,
        'amount_paise': additionalPaidPaise,
        'note': notes != null && notes.isNotEmpty
            ? 'Payment for $billNumber: $notes'
            : 'Payment for $billNumber (${method.name})',
        'timestamp': payDateMs,
        'created_at': nowMs,
        'invoice_id': invoiceId,
        'invoice_number': billNumber,
        'entry_source': 'invoice_payment',
        'payment_method': method.name,
      });
    });
  }

  Future<List<InvoicePayment>> getInvoicePayments(int invoiceId) async {
    final db = await database;
    final rows = await db.query(
      'invoice_payments',
      where: 'invoice_id = ?',
      whereArgs: [invoiceId],
      orderBy: 'payment_date DESC, id DESC',
    );
    return rows.map(InvoicePayment.fromMap).toList();
  }

  Future<List<Invoice>> getUnlinkedFinalizedInvoices() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT i.* FROM invoices i
      WHERE i.status = 'finalized'
        AND NOT EXISTS (
          SELECT 1 FROM transactions t
          WHERE t.invoice_id = i.id AND t.entry_source = 'invoice_sale'
        )
      ORDER BY i.invoice_date DESC, i.id DESC
    ''');
    return rows.map((r) => Invoice.fromMap(r)).toList();
  }

  Future<void> linkHistoricalInvoiceToKhata(int invoiceId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'invoices',
        where: 'id = ? AND status = ?',
        whereArgs: [invoiceId, InvoiceStatus.finalized.name],
      );
      if (rows.isEmpty) return;
      final inv = Invoice.fromMap(rows.first);
      await _linkFinalizedInvoiceToKhataTxn(
        txn,
        invoiceId,
        inv,
        inv.invoiceNumber,
      );
    });
  }

  Future<void> adjustProductStock({
    required int productId,
    required StockMovementType movementType,
    required double quantityDelta,
    String? reason,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        columns: ['name', 'current_stock'],
        where: 'id = ?',
        whereArgs: [productId],
      );
      if (rows.isEmpty) throw StateError('Product not found.');
      final prevStock = (rows.first['current_stock'] as num?)?.toDouble() ?? 0.0;
      final remaining = double.parse((prevStock + quantityDelta).toStringAsFixed(4));
      if (remaining < -1e-9) {
        throw InsufficientStockException(
          rows.first['name'] as String,
          available: prevStock,
          requested: quantityDelta.abs(),
        );
      }
      final safeRemaining = remaining < 0 ? 0.0 : remaining;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await txn.update(
        'products',
        {'current_stock': safeRemaining, 'updated_at': nowMs},
        where: 'id = ?',
        whereArgs: [productId],
      );
      await txn.insert('stock_movements', {
        'product_id': productId,
        'movement_type': movementType.name,
        'previous_qty': prevStock,
        'quantity_delta': quantityDelta,
        'remaining_qty': safeRemaining,
        'reason': reason,
        'created_at': nowMs,
      });
    });
  }

  Future<List<StockMovement>> getStockMovements(int productId) async {
    final db = await database;
    final rows = await db.query(
      'stock_movements',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(StockMovement.fromMap).toList();
  }

  Future<List<StockMovement>> getAllStockMovements() async {
    final db = await database;
    final rows = await db.query(
      'stock_movements',
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(StockMovement.fromMap).toList();
  }

  Future<List<InvoicePayment>> getAllInvoicePayments() async {
    final db = await database;
    final rows = await db.query(
      'invoice_payments',
      orderBy: 'payment_date DESC, id DESC',
    );
    return rows.map(InvoicePayment.fromMap).toList();
  }

  Future<Invoice?> getInvoiceById(int id) async {
    final db = await database;
    final rows = await db.query(
      'invoices',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    final itemRows = await db.query(
      'invoice_items',
      where: 'invoice_id = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    return Invoice.fromMap(
      rows.first,
      items: itemRows.map(InvoiceItem.fromMap).toList(),
    );
  }

  Future<List<Invoice>> getInvoices() async {
    final db = await database;
    final invoiceRows = await db.query(
      'invoices',
      orderBy: 'invoice_date DESC, id DESC',
    );
    if (invoiceRows.isEmpty) return [];

    final itemRows = await db.query('invoice_items', orderBy: 'id ASC');
    final itemsByInvoice = <int, List<InvoiceItem>>{};
    for (final row in itemRows) {
      final item = InvoiceItem.fromMap(row);
      final invId = item.invoiceId;
      if (invId != null) {
        itemsByInvoice.putIfAbsent(invId, () => []).add(item);
      }
    }

    return invoiceRows.map((row) {
      final id = row['id'] as int;
      return Invoice.fromMap(row, items: itemsByInvoice[id] ?? const []);
    }).toList();
  }

  // --- Expenses ---
  Future<int> insertExpense(Expense expense) async {
    if (expense.amountPaise <= 0) {
      throw ArgumentError('Expense amount must be greater than 0.');
    }
    if (expense.paidPaise < 0 || expense.paidPaise > expense.amountPaise) {
      throw ArgumentError('Paid amount cannot be negative or exceed total.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        'expenses',
        columns: ['id'],
        where: 'client_expense_id = ?',
        whereArgs: [expense.clientExpenseId],
      );
      if (existing.isNotEmpty) return existing.first['id'] as int;

      final expenseId = await txn.insert(
        'expenses',
        expense.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      if (expense.paidPaise > 0) {
        await txn.insert('expense_payments', {
          'client_payment_id': 'exp_init_${expense.clientExpenseId}',
          'expense_id': expenseId,
          'amount_paise': expense.paidPaise,
          'payment_method': expense.paymentMethod.name,
          'payment_date': expense.expenseDate.millisecondsSinceEpoch,
          'reference_number': expense.referenceNumber,
          'notes': expense.notes,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
      return expenseId;
    });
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
    if (amountPaise <= 0) {
      throw ArgumentError('Payment amount must be greater than 0.');
    }
    final db = await database;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final payRef = clientPaymentId ?? 'exp_pay_${expenseId}_$nowMs';

    await db.transaction((txn) async {
      final existingPay = await txn.query(
        'expense_payments',
        columns: ['id'],
        where: 'client_payment_id = ?',
        whereArgs: [payRef],
      );
      if (existingPay.isNotEmpty) return;

      final rows = await txn.query(
        'expenses',
        where: 'id = ?',
        whereArgs: [expenseId],
      );
      if (rows.isEmpty) throw StateError('Expense not found.');
      if ((rows.first['is_voided'] as int? ?? 0) == 1) {
        throw StateError('Cannot pay a voided expense.');
      }
      final currentPaid = (rows.first['paid_paise'] as int?) ?? 0;
      final total = rows.first['amount_paise'] as int;
      final newPaid = currentPaid + amountPaise;
      if (newPaid > total) {
        throw ArgumentError('Payment exceeds pending expense amount.');
      }

      await txn.update(
        'expenses',
        {
          'paid_paise': newPaid,
          'payment_method': method.name,
          'updated_at': nowMs,
        },
        where: 'id = ?',
        whereArgs: [expenseId],
      );

      await txn.insert('expense_payments', {
        'client_payment_id': payRef,
        'expense_id': expenseId,
        'amount_paise': amountPaise,
        'payment_method': method.name,
        'payment_date': (paymentDate ?? DateTime.now()).millisecondsSinceEpoch,
        'reference_number': referenceNumber,
        'notes': notes,
        'created_at': nowMs,
      });
    });
  }

  Future<void> voidExpense(int expenseId) async {
    final db = await database;
    await db.update(
      'expenses',
      {
        'is_voided': 1,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [expenseId],
    );
  }

  Future<List<Expense>> getExpenses({bool includeVoided = false}) async {
    final db = await database;
    final rows = await db.query(
      'expenses',
      where: includeVoided ? null : 'is_voided = 0',
      orderBy: 'expense_date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<List<ExpensePayment>> getExpensePayments(int expenseId) async {
    final db = await database;
    final rows = await db.query(
      'expense_payments',
      where: 'expense_id = ?',
      whereArgs: [expenseId],
      orderBy: 'payment_date DESC, id DESC',
    );
    return rows.map(ExpensePayment.fromMap).toList();
  }

  Future<List<String>> getCustomExpenseCategories() async {
    final db = await database;
    final rows = await db.query(
      'expense_categories',
      columns: ['name'],
      where: 'is_archived = 0',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map((r) => r['name'] as String).toList();
  }

  Future<void> insertExpenseCategory(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final db = await database;
    await db.insert(
      'expense_categories',
      {
        'name': clean,
        'is_archived': 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // --- Purchases (Atomic Stock + Supplier Khata Integration) ---
  Future<int> insertPurchase(Purchase purchase) async {
    if (purchase.items.isEmpty) {
      throw ArgumentError('Purchase must have at least one item.');
    }
    if (purchase.paidPaise < 0 || purchase.paidPaise > purchase.totalPaise) {
      throw ArgumentError('Paid amount cannot be negative or exceed total.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        'purchases',
        columns: ['id'],
        where: 'client_purchase_id = ?',
        whereArgs: [purchase.clientPurchaseId],
      );
      if (existing.isNotEmpty) return existing.first['id'] as int;

      final purNum = purchase.status == PurchaseStatus.finalized
          ? await _allocateNextBillNumberTxn(txn, 'PUR')
          : 'DRAFT-PUR-${DateTime.now().microsecondsSinceEpoch}';

      final toInsert = purchase.copyWith(purchaseNumber: purNum);
      final purId = await txn.insert('purchases', toInsert.toMap());
      for (final item in toInsert.items) {
        await txn.insert(
          'purchase_items',
          item.copyWith(purchaseId: purId).toMap(),
        );
      }

      if (purchase.status == PurchaseStatus.finalized) {
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        // 1. Increase stock for tracked products
        for (final item in toInsert.items) {
          final pid = item.productId;
          if (pid == null) continue;
          final rows = await txn.query(
            'products',
            columns: ['current_stock', 'track_inventory'],
            where: 'id = ?',
            whereArgs: [pid],
          );
          if (rows.isEmpty) continue;
          if ((rows.first['track_inventory'] as int? ?? 1) != 1) continue;
          final prev = (rows.first['current_stock'] as num?)?.toDouble() ?? 0.0;
          final next = double.parse((prev + item.quantity).toStringAsFixed(4));
          await txn.update(
            'products',
            {'current_stock': next, 'updated_at': nowMs},
            where: 'id = ?',
            whereArgs: [pid],
          );
          await txn.insert('stock_movements', {
            'product_id': pid,
            'movement_type': StockMovementType.stockIn.name,
            'previous_qty': prev,
            'quantity_delta': item.quantity,
            'remaining_qty': next,
            'reason': 'Purchase $purNum',
            'created_at': nowMs,
          });
        }

        // 2. Update Supplier Khata (Udhar = payable, Jama = paid)
        final txnMs = purchase.purchaseDate.millisecondsSinceEpoch;
        if (purchase.totalPaise > 0) {
          await txn.insert(
            'transactions',
            {
              'client_txn_id': 'pur_bill_${purchase.clientPurchaseId}',
              'party_id': purchase.supplierId,
              'type': TransactionType.udhar.name,
              'amount_paise': purchase.totalPaise,
              'note': 'Purchase $purNum',
              'timestamp': txnMs,
              'created_at': nowMs,
              'entry_source': 'purchase_bill',
              'payment_method': purchase.paymentMethod.name,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        if (purchase.paidPaise > 0) {
          await txn.insert(
            'transactions',
            {
              'client_txn_id': 'pur_pay_${purchase.clientPurchaseId}',
              'party_id': purchase.supplierId,
              'type': TransactionType.jama.name,
              'amount_paise': purchase.paidPaise,
              'note': 'Payment for Purchase $purNum',
              'timestamp': txnMs,
              'created_at': nowMs,
              'entry_source': 'purchase_payment',
              'payment_method': purchase.paymentMethod.name,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
      return purId;
    });
  }

  Future<List<Purchase>> getPurchases() async {
    final db = await database;
    final rows = await db.query(
      'purchases',
      orderBy: 'purchase_date DESC, id DESC',
    );
    if (rows.isEmpty) return [];
    final itemRows = await db.query('purchase_items', orderBy: 'id ASC');
    final byPur = <int, List<PurchaseItem>>{};
    for (final r in itemRows) {
      final item = PurchaseItem.fromMap(r);
      if (item.purchaseId != null) {
        byPur.putIfAbsent(item.purchaseId!, () => []).add(item);
      }
    }
    return rows
        .map((r) => Purchase.fromMap(r, items: byPur[r['id'] as int] ?? const []))
        .toList();
  }

  // --- Sales & Purchase Returns ---
  Future<int> insertSalesReturn(
    SalesReturn ret, {
    List<({int productId, double qty})> restoreItems = const [],
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final existing = await txn.query(
        'sales_returns',
        columns: ['id'],
        where: 'client_return_id = ?',
        whereArgs: [ret.clientReturnId],
      );
      if (existing.isNotEmpty) return existing.first['id'] as int;

      final cnNum = await _allocateNextBillNumberTxn(txn, 'CN');
      final retId = await txn.insert('sales_returns', {
        ...ret.toMap(),
        'credit_note_number': cnNum,
      });

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (!ret.isDamaged) {
        for (final item in restoreItems) {
          final rows = await txn.query(
            'products',
            columns: ['current_stock', 'track_inventory'],
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          if (rows.isEmpty || (rows.first['track_inventory'] as int? ?? 1) != 1) {
            continue;
          }
          final prev = (rows.first['current_stock'] as num?)?.toDouble() ?? 0.0;
          final next = double.parse((prev + item.qty).toStringAsFixed(4));
          await txn.update(
            'products',
            {'current_stock': next, 'updated_at': nowMs},
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          await txn.insert('stock_movements', {
            'product_id': item.productId,
            'movement_type': StockMovementType.saleReversal.name,
            'previous_qty': prev,
            'quantity_delta': item.qty,
            'remaining_qty': next,
            'invoice_id': ret.invoiceId,
            'invoice_number': ret.invoiceNumber,
            'reason': 'Sales Return $cnNum',
            'created_at': nowMs,
          });
        }
      }

      if (ret.totalRefundPaise > 0) {
        await txn.insert(
          'transactions',
          {
            'client_txn_id': 'sr_${ret.clientReturnId}',
            'party_id': ret.customerId,
            'type': TransactionType.jama.name,
            'amount_paise': ret.totalRefundPaise,
            'note': 'Credit Note $cnNum (${ret.invoiceNumber})',
            'timestamp': ret.returnDate.millisecondsSinceEpoch,
            'created_at': nowMs,
            'invoice_id': ret.invoiceId,
            'invoice_number': ret.invoiceNumber,
            'entry_source': 'payment_reversal',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      return retId;
    });
  }

  // --- Backup & Export ---
  Future<String> exportToJson() async {
    final db = await database;
    final profile = await db.query('business_profile');
    final parties = await db.query('parties');
    final transactions = await db.query('transactions');
    final products = await db.query('products');
    final invoices = await db.query('invoices');
    final invoiceItems = await db.query('invoice_items');
    final invoiceCounters = await db.query('invoice_counters');
    final stockMovements = await db.query('stock_movements');
    final invoicePayments = await db.query('invoice_payments');
    final expenseCategories = await db.query('expense_categories');
    final expenses = await db.query('expenses');
    final expensePayments = await db.query('expense_payments');
    final purchases = await db.query('purchases');
    final purchaseItems = await db.query('purchase_items');
    final salesReturns = await db.query('sales_returns');
    final purchaseReturns = await db.query('purchase_returns');

    final payload = {
      'app': 'BizKhata',
      'schema_version': 9,
      'exported_at': DateTime.now().toIso8601String(),
      'business_profile': profile,
      'parties': parties,
      'transactions': transactions,
      'products': products,
      'invoices': invoices,
      'invoice_items': invoiceItems,
      'invoice_counters': invoiceCounters,
      'stock_movements': stockMovements,
      'invoice_payments': invoicePayments,
      'expense_categories': expenseCategories,
      'expenses': expenses,
      'expense_payments': expensePayments,
      'purchases': purchases,
      'purchase_items': purchaseItems,
      'sales_returns': salesReturns,
      'purchase_returns': purchaseReturns,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
