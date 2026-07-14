import 'package:nomadledger/data/datasources/local/liability_datasource.dart';
import 'package:nomadledger/data/models/liability_model.dart';
import 'package:nomadledger/domain/repositories/liability_repository.dart';

class LiabilityRepositoryImpl implements LiabilityRepository {
  final LiabilityDatasource _datasource = LiabilityDatasource();

  @override
  Future<int> insert(LiabilityModel liability) => _datasource.insert(liability);

  @override
  Future<List<LiabilityModel>> getAll() => _datasource.getAll();

  @override
  Future<LiabilityModel?> getById(int id) => _datasource.getById(id);

  @override
  Future<int> update(LiabilityModel liability) => _datasource.update(liability);

  @override
  Future<int> delete(int id) => _datasource.delete(id);

  @override
  Future<double> getTotalRemaining() => _datasource.getTotalRemaining();

  @override
  Future<double> getTotalRemainingAtDate(DateTime date) =>
      _datasource.getTotalRemainingAtDate(date);
}