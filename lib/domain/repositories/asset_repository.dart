import 'package:nomadledger/data/models/asset_detail_model.dart';
import 'package:nomadledger/data/models/asset_model.dart';

abstract class AssetRepository {
  Future<List<AssetModel>> getAll();
  Future<AssetModel?> getById(int id);
  Future<List<AssetModel>> getByType(String type);
  Future<void> insert(AssetModel asset);
  Future<void> update(AssetModel asset);
  Future<void> delete(int id);
  Future<double> getTotalValue();
  Future<double> getTotalValueAtDate(DateTime date);

  // Asset Details
  Future<void> insertDetail(AssetDetailModel detail);
  Future<List<AssetDetailModel>> getDetailsByAssetId(int assetId);
  Future<List<AssetDetailModel>> getAllDetails();
  Future<void> updateDetail(AssetDetailModel detail);
  Future<void> deleteDetail(int id);
  Future<double> getDetailsTotalValue(int assetId);
}