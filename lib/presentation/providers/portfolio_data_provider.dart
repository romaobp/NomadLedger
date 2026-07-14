import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/repositories/asset_repository_impl.dart';
import 'package:nomadledger/data/repositories/liability_repository_impl.dart';

class PortfolioData {
  final double totalAssets;
  final double totalLiabilities;
  final double patrimonioNeto;
  final double cambioPatrimonio; // % vs mes anterior
  final bool positivo; // true si subió
  final Map<String, double> assetsByCategory;
  final Map<String, double> liabilitiesByType;
  final List<double> patrimonioHistorico; // últimos 6 meses
  final List<String> patrimonioLabels; // etiquetas de meses

  PortfolioData({
    required this.totalAssets,
    required this.totalLiabilities,
    required this.patrimonioNeto,
    required this.cambioPatrimonio,
    required this.positivo,
    required this.assetsByCategory,
    required this.liabilitiesByType,
    required this.patrimonioHistorico,
    required this.patrimonioLabels,
  });
}

final portfolioDataProvider = FutureProvider<PortfolioData>((ref) async {
  final assetRepo = AssetRepositoryImpl();
  final liabilityRepo = LiabilityRepositoryImpl();

  final assets = await assetRepo.getAll();
  final liabilities = await liabilityRepo.getAll();

  final totalAssets = assets.fold(0.0, (s, a) => s + a.value);
  final totalLiabilities = liabilities.fold(0.0, (s, l) => s + l.remainingAmount);
  final patrimonio = totalAssets - totalLiabilities;

  // Calcular cambio vs mes pasado
  final assetsLastMonth = await assetRepo.getTotalValueAtDate(
    DateTime.now().subtract(const Duration(days: 30)),
  );
  final liabilitiesLastMonth = await liabilityRepo.getTotalRemainingAtDate(
    DateTime.now().subtract(const Duration(days: 30)),
  );
  final patrimonioLastMonth = assetsLastMonth - liabilitiesLastMonth;

  final cambio = patrimonioLastMonth > 0
      ? ((patrimonio - patrimonioLastMonth) / patrimonioLastMonth * 100)
      : 0.0;

  // Activos por categoría
  final assetsByCategory = <String, double>{};
  for (final a in assets) {
    assetsByCategory[a.category] = (assetsByCategory[a.category] ?? 0) + a.value;
  }

  // Pasivos por tipo
  final liabilitiesByType = <String, double>{};
  for (final l in liabilities) {
    liabilitiesByType[l.type] = (liabilitiesByType[l.type] ?? 0) + l.remainingAmount;
  }

  // Patrimonio histórico (últimos 6 meses)
  final patrimonioHistorico = <double>[];
  final patrimonioLabels = <String>[];
  final now = DateTime.now();
  for (var i = 5; i >= 0; i--) {
    final month = DateTime(now.year, now.month - i, 1);
    final end = DateTime(month.year, month.month + 1, 0);
    final assetsAtDate = await assetRepo.getTotalValueAtDate(end);
    final liabilitiesAtDate = await liabilityRepo.getTotalRemainingAtDate(end);
    patrimonioHistorico.add(assetsAtDate - liabilitiesAtDate);
    patrimonioLabels.add(month.month.toString().padLeft(2, '0'));
  }

  return PortfolioData(
    totalAssets: totalAssets,
    totalLiabilities: totalLiabilities,
    patrimonioNeto: patrimonio,
    cambioPatrimonio: cambio,
    positivo: cambio >= 0,
    assetsByCategory: assetsByCategory,
    liabilitiesByType: liabilitiesByType,
    patrimonioHistorico: patrimonioHistorico,
    patrimonioLabels: patrimonioLabels,
  );
});