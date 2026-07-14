import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/budget_model.dart';

class BudgetDatasource {
  final _db = DatabaseHelper();

  Future<int> insert(BudgetModel budget) async {
    final db = await _db.database;
    return db.insert('budgets', budget.toMap());
  }

  Future<List<BudgetModel>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('budgets', orderBy: 'startDate DESC');
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<int> update(BudgetModel budget) async {
    final db = await _db.database;
    return db.update('budgets', budget.toMap(), where: 'id = ?', whereArgs: [budget.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
