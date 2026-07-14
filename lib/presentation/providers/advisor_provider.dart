import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/gemini_service.dart';
import 'package:nomadledger/data/repositories/asset_repository_impl.dart';
import 'package:nomadledger/data/repositories/liability_repository_impl.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) => GeminiService());

final chatMessagesProvider = StateNotifierProvider<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier(ref.read(geminiServiceProvider));
});

final chatLoadingProvider = StateProvider<bool>((ref) => false);

final apiKeyProvider = FutureProvider<String?>((ref) async {
  final service = ref.read(geminiServiceProvider);
  final provider = await service.getSelectedProvider();
  return service.getApiKey(provider: provider.id);
});

/// Builds a compact financial context string to inject into every Gemini call.
Future<String> _buildFinancialContext() async {
  try {
    final txRepo = TransactionRepositoryImpl();
    final assetRepo = AssetRepositoryImpl();
    final liabilityRepo = LiabilityRepositoryImpl();

    final ingresos = await txRepo.getTotalByType('ingreso');
    final gastos = await txRepo.getTotalByType('gasto');
    final gastosCat = await txRepo.getTotalByCategory('gasto');
    final totalAssets = await assetRepo.getTotalValue();
    final totalLiabilities = await liabilityRepo.getTotalRemaining();
    final patrimonioNeto = totalAssets - totalLiabilities;
    final balance = ingresos - gastos;

    final buffer = StringBuffer();
    buffer.writeln('- Ingresos totales registrados: \$${ingresos.toStringAsFixed(2)}');
    buffer.writeln('- Gastos totales registrados: \$${gastos.toStringAsFixed(2)}');
    buffer.writeln('- Balance (ingresos - gastos): \$${balance.toStringAsFixed(2)}');
    buffer.writeln('- Total activos: \$${totalAssets.toStringAsFixed(2)}');
    buffer.writeln('- Total pasivos (deudas): \$${totalLiabilities.toStringAsFixed(2)}');
    buffer.writeln('- Patrimonio neto: \$${patrimonioNeto.toStringAsFixed(2)}');

    if (gastosCat.isNotEmpty) {
      buffer.writeln('- Distribución de gastos por categoría:');
      for (final entry in gastosCat.entries) {
        buffer.writeln('  · ${entry.key}: \$${entry.value.toStringAsFixed(2)}');
      }
    }

    return buffer.toString();
  } catch (_) {
    // If DB not ready yet, return empty — the advisor still works without context
    return '';
  }
}

class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  final GeminiService _service;

  ChatNotifier(this._service) : super([]);

  void addMessage(ChatMessage msg) {
    state = [...state, msg];
  }

  Future<void> sendMessage(String text) async {
    final provider = await _service.getSelectedProvider();
    final key = await _service.getApiKey(provider: provider.id);
    if (key == null || key.isEmpty) {
      addMessage(ChatMessage(
        role: 'assistant',
        text: '⚠️ Configura tu API key para **${provider.displayName}** en Ajustes → IA & Modelos.\n\nObtén una key gratis en: ${provider.apiKeyUrl}',
      ));
      return;
    }

    addMessage(ChatMessage(role: 'user', text: text));

    try {
      final financialContext = await _buildFinancialContext();
      final response = await _service.sendMessage(key, state, text, financialContext: financialContext);
      addMessage(ChatMessage(role: 'assistant', text: response));
    } catch (e) {
      addMessage(ChatMessage(
        role: 'assistant',
        text: '❌ Error: ${e.toString().replaceAll('Exception: ', '')}',
      ));
    }
  }

  void clearChat() {
    state = [];
  }
}
