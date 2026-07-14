import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/liability_model.dart';
import 'package:nomadledger/data/repositories/liability_repository_impl.dart';
import 'package:nomadledger/domain/repositories/liability_repository.dart';

final liabilityRepositoryProvider = Provider<LiabilityRepository>((ref) {
  return LiabilityRepositoryImpl();
});

final liabilityListProvider = FutureProvider.autoDispose<List<LiabilityModel>>((ref) {
  final repo = ref.watch(liabilityRepositoryProvider);
  return repo.getAll();
});
