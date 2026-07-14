import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/ai_insights_service.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';
import 'package:nomadledger/presentation/providers/dashboard_provider.dart';

final aiInsightsServiceProvider = Provider<AiInsightsService>((ref) {
  return AiInsightsService(ref.read(geminiServiceProvider));
});

final spendingInsightProvider = FutureProvider.autoDispose<String>((ref) async {
  final dashboard = await ref.watch(dashboardDataProvider.future);
  final svc = ref.read(aiInsightsServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) return 'API_KEY_MISSING';

  return svc.analyzeSpendingPatterns(
    gastosPorCategoria: dashboard.gastosPorCategoria,
    balanceMensual: dashboard.balanceMensual,
    totalIngresos: dashboard.totalIngresos,
    totalGastos: dashboard.totalGastos,
    apiKey: apiKey,
  );
});
