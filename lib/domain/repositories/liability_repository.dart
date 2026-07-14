import 'package:nomadledger/data/models/liability_model.dart';

abstract class LiabilityRepository {
  Future<int> insert(LiabilityModel liability);
  Future<List<LiabilityModel>> getAll();
  Future<LiabilityModel?> getById(int id);
  Future<int> update(LiabilityModel liability);
  Future<int> delete(int id);
  Future<double> getTotalRemaining();

  /// Obtiene el total de pasivos pendientes en una fecha específica.
  Future<double> getTotalRemainingAtDate(DateTime date);
}