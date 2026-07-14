import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/transaction_model.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';
import 'package:nomadledger/domain/repositories/transaction_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl();
});

final transactionListProvider = FutureProvider.autoDispose<List<TransactionModel>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getAll(limit: 50);
});

final transactionByTypeProvider = FutureProvider.autoDispose.family<List<TransactionModel>, String>(
  (ref, type) async {
    final repo = ref.watch(transactionRepositoryProvider);
    return repo.getAll(type: type, limit: 50);
  },
);

final totalIngresosProvider = FutureProvider.autoDispose<double>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getTotalByType('ingreso');
});

final totalGastosProvider = FutureProvider.autoDispose<double>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getTotalByType('gasto');
});
