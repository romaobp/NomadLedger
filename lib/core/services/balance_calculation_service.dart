import 'package:nomadledger/domain/repositories/asset_repository.dart';
import 'package:nomadledger/domain/repositories/liability_repository.dart';
import 'package:nomadledger/domain/repositories/transaction_repository.dart';

/// Resultado del cálculo de balance del período.
class PeriodBalance {
  final double ingresos;
  final double gastos;
  final double balanceOperativo;
  final double variacionActivos;
  final double variacionPasivos;
  final double balanceReal;
  final double totalAssets;
  final double totalLiabilities;
  final double patrimonioNeto;
  final Map<String, double> gastosPorCategoria;
  final Map<String, double> ingresosPorCategoria;
  final Map<String, double> balanceMensual;

  PeriodBalance({
    required this.ingresos,
    required this.gastos,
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

/// Servicio para calcular balances financieros con precisión.
/// Asegura que todos los activos registrados se visualicen correctamente.
class BalanceCalculationService {
  final TransactionRepository _txRepo;
  final AssetRepository _assetRepo;
  final LiabilityRepository _liabilityRepo;

  BalanceCalculationService({
    required TransactionRepository txRepo,
    required AssetRepository assetRepo,
    required LiabilityRepository liabilityRepo,
  })  : _txRepo = txRepo,
        _assetRepo = assetRepo,
        _liabilityRepo = liabilityRepo;

  /// Calcula el balance real del período incluyendo variación de activos/pasivos.
  /// Esto corrige el error de ocultamiento donde solo se mostraba el balance operativo.
  Future<PeriodBalance> calculatePeriodBalance({
    required DateTime periodStart,
    required DateTime periodEnd,
  }) async {
    // 1. Balance operativo (ingresos - gastos)
    final ingresos = await _txRepo.getTotalByTypeInRange('ingreso', periodStart, periodEnd);
    final gastos = await _txRepo.getTotalByTypeInRange('gasto', periodStart, periodEnd);
    final balanceOperativo = ingresos - gastos;

    // 2. Gastos e ingresos por categoría
    final gastosCat = await _txRepo.getTotalByCategoryInRange('gasto', periodStart, periodEnd);
    final ingresosCat = await _txRepo.getTotalByCategoryInRange('ingreso', periodStart, periodEnd);

    // 3. Variación de activos en el período
    final assetsStart = await _assetRepo.getTotalValueAtDate(
      periodStart.subtract(const Duration(days: 1)),
    );
    final assetsEnd = await _assetRepo.getTotalValueAtDate(periodEnd);
    final variacionActivos = assetsEnd - assetsStart;

    // 4. Variación de pasivos en el período
    final liabilitiesStart = await _liabilityRepo.getTotalRemainingAtDate(
      periodStart.subtract(const Duration(days: 1)),
    );
    final liabilitiesEnd = await _liabilityRepo.getTotalRemainingAtDate(periodEnd);
    final variacionPasivos = liabilitiesEnd - liabilitiesStart;

    // 5. Balance real = operativo + variación activos - variación pasivos
    final balanceReal = balanceOperativo + variacionActivos - variacionPasivos;

    // 6. Patrimonio neto actual
    final patrimonioNeto = assetsEnd - liabilitiesEnd;

    // 7. Balance mensual (últimos 6 meses)
    final now = DateTime.now();
    final balanceMensual = <String, double>{};
    for (var i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final end = DateTime(month.year, month.month + 1, 0);
      final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
      final txns = await _txRepo.getByDateRange(
        DateTime(month.year, month.month, 1),
        DateTime(end.year, end.month, end.day, 23, 59, 59),
      );
      double neto = 0;
      for (final t in txns) {
        neto += t.type == 'ingreso' ? t.amount : -t.amount;
      }
      balanceMensual[key] = neto;
    }

    return PeriodBalance(
      ingresos: ingresos,
      gastos: gastos,
      balanceOperativo: balanceOperativo,
      variacionActivos: variacionActivos,
      variacionPasivos: variacionPasivos,
      balanceReal: balanceReal,
      totalAssets: assetsEnd,
      totalLiabilities: liabilitiesEnd,
      patrimonioNeto: patrimonioNeto,
      gastosPorCategoria: gastosCat,
      ingresosPorCategoria: ingresosCat,
      balanceMensual: balanceMensual,
    );
  }
}