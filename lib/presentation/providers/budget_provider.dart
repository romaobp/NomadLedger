import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/local/budget_datasource.dart';
import 'package:nomadledger/data/models/budget_model.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';

final budgetDatasourceProvider = Provider<BudgetDatasource>(
  (_) => BudgetDatasource(),
);

/// Budgets enriched with actual spending from transactions.
final budgetListProvider =
    FutureProvider.autoDispose<List<BudgetModel>>((ref) async {
  final ds = ref.read(budgetDatasourceProvider);
  final txRepo = TransactionRepositoryImpl();

  final budgets = await ds.getAll();
  final enriched = <BudgetModel>[];

  for (final b in budgets) {
    // Sum transactions for this budget's category in its date range
    final end = b.endDate ?? DateTime.now();
    final txns = await txRepo.getByDateRange(b.startDate, end);
    final spent = txns
        .where((t) => t.type == 'gasto' && t.category == b.category)
        .fold(0.0, (s, t) => s + t.amount);
    enriched.add(b.copyWith(spentAmount: spent));
  }

  return enriched;
});
