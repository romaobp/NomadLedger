import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/local/trip_datasource.dart';
import 'package:nomadledger/data/models/trip_model.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';

final tripDatasourceProvider = Provider<TripDatasource>((_) => TripDatasource());

final tripListProvider = FutureProvider.autoDispose<List<TripModel>>((ref) async {
  final ds = ref.read(tripDatasourceProvider);
  final txRepo = TransactionRepositoryImpl();
  final trips = await ds.getAll();

  final enriched = <TripModel>[];
  for (final t in trips) {
    final end = t.endDate ?? DateTime.now();
    final txns = await txRepo.getByDateRange(t.startDate, end);
    final tripTxns = t.isActive
        ? txns.where((tx) => tx.type == 'gasto').toList()
        : txns.where((tx) => tx.type == 'gasto' && tx.isTripRelated && tx.tripName == t.name).toList();
    final spent = tripTxns.fold(0.0, (s, tx) => s + tx.amount);
    enriched.add(t.copyWith(spentAmount: spent));
  }
  return enriched;
});

final activeTripProvider = FutureProvider.autoDispose<TripModel?>((ref) async {
  final trips = await ref.watch(tripListProvider.future);
  try {
    return trips.firstWhere((t) => t.isActive);
  } catch (_) {
    return null;
  }
});

final tripSpendingByCategoryProvider =
    FutureProvider.autoDispose.family<Map<String, double>, TripModel>((ref, trip) async {
  final txRepo = TransactionRepositoryImpl();
  final end = trip.endDate ?? DateTime.now();
  final txns = await txRepo.getByDateRange(trip.startDate, end);
  final relevant = txns.where((t) => t.type == 'gasto').toList();
  final map = <String, double>{};
  for (final t in relevant) {
    map[t.category] = (map[t.category] ?? 0) + t.amount;
  }
  return map;
});
