import 'package:nomadledger/core/database/database_helper.dart';
import 'package:nomadledger/data/models/cash_withdrawal_model.dart';

class CashWithdrawalDatasource {
  final _db = DatabaseHelper();

  Future<int> insertWithdrawal(CashWithdrawalModel w) async {
    final db = await _db.database;
    return db.insert('cash_withdrawals', w.toMap());
  }

  Future<int> insertExpense(CashExpenseModel e) async {
    final db = await _db.database;
    return db.insert('cash_expenses', e.toMap());
  }

  Future<List<CashWithdrawalModel>> getAllWithdrawals() async {
    final db = await _db.database;
    final rows = await db.query('cash_withdrawals', orderBy: 'date DESC');
    final withdrawals = rows.map(CashWithdrawalModel.fromMap).toList();

    // Load expenses for each withdrawal
    final result = <CashWithdrawalModel>[];
    for (final w in withdrawals) {
      final expRows = await db.query(
        'cash_expenses',
        where: 'withdrawalId = ?',
        whereArgs: [w.id],
        orderBy: 'date DESC',
      );
      result.add(w.copyWith(expenses: expRows.map(CashExpenseModel.fromMap).toList()));
    }
    return result;
  }

  Future<int> deleteWithdrawal(int id) async {
    final db = await _db.database;
    return db.delete('cash_withdrawals', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteExpense(int id) async {
    final db = await _db.database;
    return db.delete('cash_expenses', where: 'id = ?', whereArgs: [id]);
  }
}
