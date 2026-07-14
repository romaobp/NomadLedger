import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/transaction_model.dart';

class TransactionDatasource {
  final DatabaseHelper _db = DatabaseHelper();

  Future<int> insert(TransactionModel transaction) async {
    final db = await _db.database;
    return await db.insert('transactions', transaction.toMap());
  }

  Future<List<TransactionModel>> getAll({String? type, int? limit, int? offset}) async {
    final db = await _db.database;
    final where = type != null ? 'type = ?' : null;
    final whereArgs = type != null ? [type] : null;

    final maps = await db.query(
      'transactions',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map((m) => TransactionModel.fromMap(m)).toList();
  }

  Future<List<TransactionModel>> getByDateRange(DateTime start, DateTime end) async {
    final db = await _db.database;
    final maps = await db.query(
      'transactions',
      where: 'date >= ? AND date <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'date DESC',
    );
    return maps.map((m) => TransactionModel.fromMap(m)).toList();
  }

  Future<TransactionModel?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('transactions', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return TransactionModel.fromMap(maps.first);
  }

  Future<int> update(TransactionModel transaction) async {
    final db = await _db.database;
    return await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalByType(String type) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE type = ?',
      [type],
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<Map<String, double>> getTotalByCategory(String type) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT category, SUM(amount) as total FROM transactions WHERE type = ? GROUP BY category',
      [type],
    );
    return {for (var r in result) r['category'] as String: (r['total'] as num).toDouble()};
  }

  Future<double> getTotalByTypeInRange(String type, DateTime start, DateTime end) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE type = ? AND date >= ? AND date <= ?',
      [type, start.toIso8601String(), end.toIso8601String()],
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<Map<String, double>> getTotalByCategoryInRange(String type, DateTime start, DateTime end) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT category, SUM(amount) as total FROM transactions WHERE type = ? AND date >= ? AND date <= ? GROUP BY category',
      [type, start.toIso8601String(), end.toIso8601String()],
    );
    return {for (var r in result) r['category'] as String: (r['total'] as num).toDouble()};
  }
}