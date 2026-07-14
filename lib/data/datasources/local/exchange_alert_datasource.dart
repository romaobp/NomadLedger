import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/exchange_alert_model.dart';

class ExchangeAlertDatasource {
  final _db = DatabaseHelper();

  Future<int> insert(ExchangeAlertModel alert) async {
    final db = await _db.database;
    return db.insert('exchange_alerts', alert.toMap());
  }

  Future<List<ExchangeAlertModel>> getAll() async {
    final db = await _db.database;
    final rows =
        await db.query('exchange_alerts', orderBy: 'createdAt DESC');
    return rows.map(ExchangeAlertModel.fromMap).toList();
  }

  Future<List<ExchangeAlertModel>> getActive() async {
    final db = await _db.database;
    final rows = await db.query('exchange_alerts',
        where: 'isActive = 1', orderBy: 'createdAt DESC');
    return rows.map(ExchangeAlertModel.fromMap).toList();
  }

  Future<int> update(ExchangeAlertModel alert) async {
    final db = await _db.database;
    return db.update('exchange_alerts', alert.toMap(),
        where: 'id = ?', whereArgs: [alert.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('exchange_alerts', where: 'id = ?', whereArgs: [id]);
  }
}
