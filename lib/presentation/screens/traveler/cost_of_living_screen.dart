import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/presentation/providers/country_intelligence_provider.dart';

class CostOfLivingScreen extends ConsumerWidget {
  const CostOfLivingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Costo de Vida'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.public), text: 'Ranking Mundial'),
              Tab(icon: Icon(Icons.search), text: 'Por País'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _WorldRankingTab(),
            _CountryDetailTab(),
          ],
        ),
      ),
    );
  }
}

class _WorldRankingTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rankingAsync = ref.watch(costOfLivingWorldRankingProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Theme.of(context).colorScheme.onPrimaryContainer, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Basado en IA con datos de referencia. Los costos son estimados para viajeros mochileros.',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onPrimaryContainer),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: rankingAsync.when(
              data: (text) {
                if (text == 'API_KEY_MISSING' || text.isEmpty) {
                  return const Center(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.key, size: 48, color: Colors.orange),
                      SizedBox(height: 12),
                      Text('Configura tu API Key de Gemini\nen Ajustes para ver el ranking.', textAlign: TextAlign.center),
                    ],
                  ));
                }
                return Card(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(text, style: const TextStyle(height: 1.5)),
                  ),
                );
              },
              loading: () => const Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Generando ranking mundial...', style: TextStyle(fontSize: 12)),
                ],
              )),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 36),
                    const SizedBox(height: 8),
                    Text(e.toString().replaceAll('Exception: ', ''), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => ref.invalidate(costOfLivingWorldRankingProvider),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountryDetailTab extends ConsumerStatefulWidget {
  @override
  ConsumerState<_CountryDetailTab> createState() => _CountryDetailTabState();
}

class _CountryDetailTabState extends ConsumerState<_CountryDetailTab> {
  final _ctrl = TextEditingController();
  String _place = '';

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final detailAsync = _place.isNotEmpty ? ref.watch(costOfLivingProvider(_place)) : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  decoration: const InputDecoration(
                    labelText: 'País o ciudad (ej: Bangkok, Colombia)',
                    isDense: true,
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                  onSubmitted: (v) => setState(() => _place = v.trim()),
                  textInputAction: TextInputAction.search,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () => setState(() => _place = _ctrl.text.trim()),
                child: const Text('Buscar'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (detailAsync != null)
            SizedBox(
              height: 600,
              child: detailAsync.when(
                data: (text) {
                  if (text == 'API_KEY_MISSING') {
                    return const Center(child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.key, size: 48, color: Colors.orange),
                        SizedBox(height: 12),
                        Text('Configura tu API Key en Ajustes.', textAlign: TextAlign.center),
                      ],
                    ));
                  }
                  return Card(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(text, style: const TextStyle(height: 1.5)),
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(e.toString())),
              ),
            ),
        ],
      ),
    );
  }
}
