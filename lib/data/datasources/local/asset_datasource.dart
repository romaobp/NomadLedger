import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/asset_detail_model.dart';
import 'package:nomadledger/data/models/asset_model.dart';

class AssetDatasource {
  final DatabaseHelper _db = DatabaseHelper();

  // ─── Assets CRUD ───────────────────────────────────────────────────────────

  Future<int> insert(AssetModel asset) async {
    final db = await _db.database;
    return await db.insert('assets', asset.toMap());
  }

  Future<List<AssetModel>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('assets', orderBy: 'createdAt DESC');
    return maps.map((m) => AssetModel.fromMap(m)).toList();
  }

  Future<AssetModel?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('assets', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return AssetModel.fromMap(maps.first);
  }

  Future<List<AssetModel>> getByType(String type) async {
    final db = await _db.database;
    final maps = await db.query('assets', where: 'type = ?', whereArgs: [type]);
    return maps.map((m) => AssetModel.fromMap(m)).toList();
  }

  Future<int> update(AssetModel asset) async {
    final db = await _db.database;
    return await db.update('assets', asset.toMap(), where: 'id = ?', whereArgs: [asset.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return await db.delete('assets', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalValue() async {
    final db = await _db.database;
    final result = await db.rawQuery('SELECT COALESCE(SUM(value), 0) as total FROM assets');
    return (result.first['total'] as num).toDouble();
  }

  /// Obtiene el valor total de activos en una fecha específica (para cálculos históricos).
  Future<double> getTotalValueAtDate(DateTime date) async {
    final db = await _db.database;
    final dateStr = date.toIso8601String();
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(value), 0) as total FROM assets WHERE createdAt <= ?',
      [dateStr],
    );
    return (result.first['total'] as num).toDouble();
  }

  // ─── Asset Details CRUD ────────────────────────────────────────────────────

  Future<int> insertDetail(AssetDetailModel detail) async {
    final db = await _db.database;
    return await db.insert('asset_details', detail.toMap());
  }

  Future<List<AssetDetailModel>> getDetailsByAssetId(int assetId) async {
    final db = await _db.database;
    final maps = await db.query(
      'asset_details',
      where: 'assetId = ?',
      whereArgs: [assetId],
      orderBy: 'createdAt DESC',
    );
    return maps.map((m) => AssetDetailModel.fromMap(m)).toList();
  }

  Future<List<AssetDetailModel>> getAllDetails() async {
    final db = await _db.database;
    final maps = await db.query('asset_details', orderBy: 'createdAt DESC');
    return maps.map((m) => AssetDetailModel.fromMap(m)).toList();
  }

  Future<int> updateDetail(AssetDetailModel detail) async {
    final db = await _db.database;
    return await db.update(
      'asset_details',
      detail.toMap(),
      where: 'id = ?',
      whereArgs: [detail.id],
    );
  }

  Future<int> deleteDetail(int id) async {
    final db = await _db.database;
    return await db.delete('asset_details', where: 'id = ?', whereArgs: [id]);
  }

  /// Obtiene el valor total de detalles para un activo específico.
  Future<double> getDetailsTotalValue(int assetId) async {
    final details = await getDetailsByAssetId(assetId);
    return details.fold<double>(0.0, (sum, d) => sum + d.totalValue);
  }
}