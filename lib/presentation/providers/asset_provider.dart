import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/asset_model.dart';
import 'package:nomadledger/data/repositories/asset_repository_impl.dart';
import 'package:nomadledger/domain/repositories/asset_repository.dart';

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  return AssetRepositoryImpl();
});

final assetListProvider = FutureProvider.autoDispose<List<AssetModel>>((ref) {
  final repo = ref.watch(assetRepositoryProvider);
  return repo.getAll();
});
