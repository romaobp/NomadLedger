import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/liability_model.dart';

class LiabilityDatasource {
  final DatabaseHelper _db = DatabaseHelper();

  Future<int> insert(LiabilityModel liability) async {
    final db = await _db.database;
    return await db.insert('liabilities', liability.toMap());
  }

  Future<List<LiabilityModel>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('liabilities', orderBy: 'createdAt DESC');
    return maps.map((m) => LiabilityModel.fromMap(m)).toList();
  }

  Future<LiabilityModel?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('liabilities', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return LiabilityModel.fromMap(maps.first);
  }

  Future<int> update(LiabilityModel liability) async {
    final db = await _db.database;
    return await db.update('liabilities', liability.toMap(), where: 'id = ?', whereArgs: [liability.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return await db.delete('liabilities', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalRemaining() async {
    final db = await _db.database;
    final result =
        await db.rawQuery('SELECT COALESCE(SUM(remainingAmount), 0) as total FROM liabilities');
    return (result.first['total'] as num).toDouble();
  }

  /// Obtiene el total de pasivos pendientes en una fecha específica.
  Future<double> getTotalRemainingAtDate(DateTime date) async {
    final db = await _db.database;
    final dateStr = date.toIso8601String();
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(remainingAmount), 0) as total FROM liabilities WHERE createdAt <= ?',
      [dateStr],
    );
    return (result.first['total'] as num).toDouble();
  }
}