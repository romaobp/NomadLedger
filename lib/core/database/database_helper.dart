import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'nomad_ledger.db');

    return await openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createV1Tables(db);
    await _createV2Tables(db);
    await _createV3Tables(db);
    await _createV4Tables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createV2Tables(db);
    }
    if (oldVersion < 3) {
      await _createV3Tables(db);
    }
    if (oldVersion < 4) {
      await _createV4Tables(db);
    }
  }

  Future<void> _createV1Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS assets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('corriente', 'no_corriente')),
        category TEXT NOT NULL,
        value REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'USD',
        notes TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS liabilities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('tarjeta_credito', 'prestamo', 'hipoteca', 'otro')),
        totalAmount REAL NOT NULL,
        remainingAmount REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'USD',
        interestRate REAL,
        dueDate TEXT,
        notes TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK(type IN ('ingreso', 'gasto')),
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'USD',
        description TEXT,
        date TEXT NOT NULL,
        isRecurring INTEGER NOT NULL DEFAULT 0,
        isTripRelated INTEGER NOT NULL DEFAULT 0,
        tripName TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_transactions_date ON transactions(date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_transactions_type ON transactions(type)');
  }

  Future<void> _createV2Tables(Database db) async {
    // Cash withdrawals — track what you do with withdrawn cash
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_withdrawals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'USD',
        date TEXT NOT NULL,
        exchangeLocation TEXT,
        notes TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        withdrawalId INTEGER NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        description TEXT,
        date TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (withdrawalId) REFERENCES cash_withdrawals(id) ON DELETE CASCADE
      )
    ''');

    // Audio notes linked optionally to a transaction or withdrawal
    await db.execute('''
      CREATE TABLE IF NOT EXISTS audio_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        filePath TEXT NOT NULL,
        duration INTEGER NOT NULL DEFAULT 0,
        transcription TEXT,
        linkedTransactionId INTEGER,
        linkedWithdrawalId INTEGER,
        title TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // Budget module
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        budgetedAmount REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'USD',
        period TEXT NOT NULL DEFAULT 'mensual',
        startDate TEXT NOT NULL,
        endDate TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createV3Tables(Database db) async {
    // Active trips
    await db.execute('''
      CREATE TABLE IF NOT EXISTS trips (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        destination TEXT NOT NULL,
        country TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT,
        budgetAmount REAL NOT NULL DEFAULT 0,
        currency TEXT NOT NULL DEFAULT 'USD',
        isActive INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // Financial goals
    await db.execute('''
      CREATE TABLE IF NOT EXISTS financial_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        targetAmount REAL NOT NULL,
        currentAmount REAL NOT NULL DEFAULT 0,
        currency TEXT NOT NULL DEFAULT 'USD',
        deadline TEXT,
        category TEXT NOT NULL DEFAULT 'ahorro',
        notes TEXT,
        isCompleted INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Exchange rate alerts
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exchange_alerts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fromCurrency TEXT NOT NULL,
        toCurrency TEXT NOT NULL,
        targetRate REAL NOT NULL,
        condition TEXT NOT NULL DEFAULT 'above',
        isActive INTEGER NOT NULL DEFAULT 1,
        lastTriggered TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // Asset details (desglose de activos: cuentas, inversiones, cripto, etc.)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS asset_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        assetId INTEGER NOT NULL,
        detailType TEXT NOT NULL,
        accountNumber TEXT,
        institutionName TEXT,
        quantity REAL NOT NULL DEFAULT 1,
        unitValue REAL NOT NULL DEFAULT 0,
        linkedAccountAssetId INTEGER,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (assetId) REFERENCES assets(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createV4Tables(Database db) async {
    // Asset details — permite clasificar exactamente en qué consiste cada activo
    // y vincularlo a cuentas específicas o efectivo correspondiente
    await db.execute('''
      CREATE TABLE IF NOT EXISTS asset_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        assetId INTEGER NOT NULL,
        detailType TEXT NOT NULL CHECK(detailType IN (
          'cuenta_bancaria', 'efectivo_fisico', 'inversion',
          'cripto', 'propiedad', 'vehiculo', 'otro'
        )),
        accountNumber TEXT,
        institutionName TEXT,
        quantity REAL NOT NULL DEFAULT 1,
        unitValue REAL NOT NULL DEFAULT 0,
        linkedAccountAssetId INTEGER,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (assetId) REFERENCES assets(id) ON DELETE CASCADE,
        FOREIGN KEY (linkedAccountAssetId) REFERENCES assets(id) ON DELETE SET NULL
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}