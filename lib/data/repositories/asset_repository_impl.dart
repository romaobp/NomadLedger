import 'package:nomadledger/data/datasources/local/asset_datasource.dart';
import 'package:nomadledger/data/models/asset_detail_model.dart';
import 'package:nomadledger/data/models/asset_model.dart';
import 'package:nomadledger/domain/repositories/asset_repository.dart';

class AssetRepositoryImpl implements AssetRepository {
  final AssetDatasource _ds = AssetDatasource();

  @override
  Future<List<AssetModel>> getAll() => _ds.getAll();

  @override
  Future<AssetModel?> getById(int id) => _ds.getById(id);

  @override
  Future<List<AssetModel>> getByType(String type) => _ds.getByType(type);

  @override
  Future<void> insert(AssetModel asset) async {
    await _ds.insert(asset);
  }

  @override
  Future<void> update(AssetModel asset) async {
    await _ds.update(asset);
  }

  @override
  Future<void> delete(int id) async {
    await _ds.delete(id);
  }

  @override
  Future<double> getTotalValue() => _ds.getTotalValue();

  @override
  Future<double> getTotalValueAtDate(DateTime date) =>
      _ds.getTotalValueAtDate(date);

  // Asset Details

  @override
  Future<void> insertDetail(AssetDetailModel detail) async {
    await _ds.insertDetail(detail);
  }

  @override
  Future<List<AssetDetailModel>> getDetailsByAssetId(int assetId) =>
      _ds.getDetailsByAssetId(assetId);

  @override
  Future<List<AssetDetailModel>> getAllDetails() => _ds.getAllDetails();

  @override
  Future<void> updateDetail(AssetDetailModel detail) async {
    await _ds.updateDetail(detail);
  }

  @override
  Future<void> deleteDetail(int id) async {
    await _ds.deleteDetail(id);
  }

  @override
  Future<double> getDetailsTotalValue(int assetId) =>
      _ds.getDetailsTotalValue(assetId);
}