import 'package:nomadledger/data/datasources/local/transaction_datasource.dart';
import 'package:nomadledger/data/models/transaction_model.dart';
import 'package:nomadledger/domain/repositories/transaction_repository.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionDatasource _datasource = TransactionDatasource();

  @override
  Future<int> insert(TransactionModel transaction) => _datasource.insert(transaction);

  @override
  Future<List<TransactionModel>> getAll({String? type, int? limit, int? offset}) =>
      _datasource.getAll(type: type, limit: limit, offset: offset);

  @override
  Future<List<TransactionModel>> getByDateRange(DateTime start, DateTime end) =>
      _datasource.getByDateRange(start, end);

  @override
  Future<TransactionModel?> getById(int id) => _datasource.getById(id);

  @override
  Future<int> update(TransactionModel transaction) => _datasource.update(transaction);

  @override
  Future<int> delete(int id) => _datasource.delete(id);

  @override
  Future<double> getTotalByType(String type) => _datasource.getTotalByType(type);

  @override
  Future<Map<String, double>> getTotalByCategory(String type) => _datasource.getTotalByCategory(type);

  @override
  Future<double> getTotalByTypeInRange(String type, DateTime start, DateTime end) =>
      _datasource.getTotalByTypeInRange(type, start, end);

  @override
  Future<Map<String, double>> getTotalByCategoryInRange(String type, DateTime start, DateTime end) =>
      _datasource.getTotalByCategoryInRange(type, start, end);
}