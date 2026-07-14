import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/balance_calculation_service.dart';
import 'package:nomadledger/data/repositories/asset_repository_impl.dart';
import 'package:nomadledger/data/repositories/liability_repository_impl.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';

class DashboardData {
  final double totalIngresos;
  final double totalGastos;
  final double balanceOperativo;
  final double variacionActivos;
  final double variacionPasivos;
  final double balanceReal;
  final double totalAssets;
  final double totalLiabilities;
  final double patrimonioNeto;
  final Map<String, double> gastosPorCategoria;
  final Map<String, double> ingresosPorCategoria;
  final Map<String, double> balanceMensual; // '2026-01' -> amount

  DashboardData({
    required this.totalIngresos,
    required this.totalGastos,
    required this.balanceOperativo,
    required this.variacionActivos,
    required this.variacionPasivos,
    required this.balanceReal,
    required this.totalAssets,
    required this.totalLiabilities,
    required this.patrimonioNeto,
    required this.gastosPorCategoria,
    required this.ingresosPorCategoria,
    required this.balanceMensual,
  });
}

final dashboardDataProvider = FutureProvider<DashboardData>((ref) async {
  final txRepo = TransactionRepositoryImpl();
  final assetRepo = AssetRepositoryImpl();
  final liabilityRepo = LiabilityRepositoryImpl();

  // Usar el BalanceCalculationService para obtener datos precisos
  final balanceService = BalanceCalculationService(
    txRepo: txRepo,
    assetRepo: assetRepo,
    liabilityRepo: liabilityRepo,
  );

  final now = DateTime.now();
  final periodStart = DateTime(now.year, now.month, 1);
  final periodEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

  final periodBalance = await balanceService.calculatePeriodBalance(
    periodStart: periodStart,
    periodEnd: periodEnd,
  );

  return DashboardData(
    totalIngresos: periodBalance.ingresos,
    totalGastos: periodBalance.gastos,
    balanceOperativo: periodBalance.balanceOperativo,
    variacionActivos: periodBalance.variacionActivos,
    variacionPasivos: periodBalance.variacionPasivos,
    balanceReal: periodBalance.balanceReal,
    totalAssets: periodBalance.totalAssets,
    totalLiabilities: periodBalance.totalLiabilities,
    patrimonioNeto: periodBalance.patrimonioNeto,
    gastosPorCategoria: periodBalance.gastosPorCategoria,
    ingresosPorCategoria: periodBalance.ingresosPorCategoria,
    balanceMensual: periodBalance.balanceMensual,
  );
});