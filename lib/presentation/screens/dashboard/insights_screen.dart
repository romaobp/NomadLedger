import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/presentation/providers/ai_insights_provider.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final insightAsync = ref.watch(spendingInsightProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Análisis IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar análisis',
            onPressed: () => ref.invalidate(spendingInsightProvider),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.auto_awesome, size: 18, color: theme.colorScheme.onPrimaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'FinBot analiza tus patrones financieros reales y detecta oportunidades de mejora.',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onPrimaryContainer),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🔍 Análisis de patrones',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text('Tendencias, categorías problemáticas y oportunidades',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 16),
                    insightAsync.when(
                      data: (text) {
                        if (text == 'API_KEY_MISSING') {
                          return const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.key, size: 48, color: Colors.orange),
                              SizedBox(height: 8),
                              Text(
                                'Configura tu API Key en Ajustes → Educación Financiera IA',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13),
                              ),
                            ],
                          );
                        }
                        if (text.isEmpty) {
                          return const Text(
                            'Agrega más transacciones para obtener análisis.',
                            style: TextStyle(fontSize: 13),
                          );
                        }
                        return SelectableText(text, style: const TextStyle(height: 1.55, fontSize: 14));
                      },
                      loading: () => const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('FinBot está analizando tus finanzas...', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      error: (e, _) => Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, color: Colors.orange, size: 36),
                          const SizedBox(height: 8),
                          Text(e.toString().replaceAll('Exception: ', ''),
                              textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
