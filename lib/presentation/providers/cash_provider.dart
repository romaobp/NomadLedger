import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/local/cash_withdrawal_datasource.dart';
import 'package:nomadledger/data/models/cash_withdrawal_model.dart';

final cashDatasourceProvider = Provider<CashWithdrawalDatasource>(
  (_) => CashWithdrawalDatasource(),
);

final cashWithdrawalsProvider =
    FutureProvider.autoDispose<List<CashWithdrawalModel>>((ref) {
  return ref.read(cashDatasourceProvider).getAllWithdrawals();
});
