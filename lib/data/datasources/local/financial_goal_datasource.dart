import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/financial_goal_model.dart';

class FinancialGoalDatasource {
  final _db = DatabaseHelper();

  Future<int> insert(FinancialGoalModel goal) async {
    final db = await _db.database;
    return db.insert('financial_goals', goal.toMap());
  }

  Future<List<FinancialGoalModel>> getAll() async {
    final db = await _db.database;
    final rows =
        await db.query('financial_goals', orderBy: 'createdAt DESC');
    return rows.map(FinancialGoalModel.fromMap).toList();
  }

  Future<int> update(FinancialGoalModel goal) async {
    final db = await _db.database;
    return db.update('financial_goals', goal.toMap(),
        where: 'id = ?', whereArgs: [goal.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('financial_goals', where: 'id = ?', whereArgs: [id]);
  }
}
