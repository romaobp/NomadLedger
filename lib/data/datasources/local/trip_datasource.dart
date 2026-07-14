import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/trip_model.dart';

class TripDatasource {
  final _db = DatabaseHelper();

  Future<int> insert(TripModel trip) async {
    final db = await _db.database;
    // Deactivate all others if this one is active
    if (trip.isActive) {
      await db.update('trips', {'isActive': 0});
    }
    return db.insert('trips', trip.toMap());
  }

  Future<List<TripModel>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('trips', orderBy: 'startDate DESC');
    return rows.map(TripModel.fromMap).toList();
  }

  Future<TripModel?> getActive() async {
    final db = await _db.database;
    final rows =
        await db.query('trips', where: 'isActive = 1', limit: 1);
    if (rows.isEmpty) return null;
    return TripModel.fromMap(rows.first);
  }

  Future<int> update(TripModel trip) async {
    final db = await _db.database;
    if (trip.isActive) {
      await db.update('trips', {'isActive': 0},
          where: 'id != ?', whereArgs: [trip.id]);
    }
    return db.update('trips', trip.toMap(),
        where: 'id = ?', whereArgs: [trip.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('trips', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setActive(int id) async {
    final db = await _db.database;
    await db.update('trips', {'isActive': 0});
    await db.update('trips', {'isActive': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deactivateAll() async {
    final db = await _db.database;
    await db.update('trips', {'isActive': 0});
  }
}
