import 'package:nomadledger/data/models/transaction_model.dart';

abstract class TransactionRepository {
  Future<int> insert(TransactionModel transaction);
  Future<List<TransactionModel>> getAll({String? type, int? limit, int? offset});
  Future<List<TransactionModel>> getByDateRange(DateTime start, DateTime end);
  Future<TransactionModel?> getById(int id);
  Future<int> update(TransactionModel transaction);
  Future<int> delete(int id);
  Future<double> getTotalByType(String type);
  Future<Map<String, double>> getTotalByCategory(String type);

  /// Obtiene el total de transacciones de un tipo en un rango de fechas.
  Future<double> getTotalByTypeInRange(String type, DateTime start, DateTime end);

  /// Obtiene el total por categoría de un tipo en un rango de fechas.
  Future<Map<String, double>> getTotalByCategoryInRange(String type, DateTime start, DateTime end);
}