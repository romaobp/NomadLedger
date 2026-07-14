import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/local/financial_goal_datasource.dart';
import 'package:nomadledger/data/models/financial_goal_model.dart';

final goalDatasourceProvider =
    Provider<FinancialGoalDatasource>((_) => FinancialGoalDatasource());

final goalListProvider =
    FutureProvider.autoDispose<List<FinancialGoalModel>>((ref) {
  return ref.read(goalDatasourceProvider).getAll();
});
