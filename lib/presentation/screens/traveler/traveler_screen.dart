import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/core/services/currency_config.dart';
import 'package:nomadledger/presentation/providers/country_intelligence_provider.dart';
import 'package:nomadledger/presentation/providers/country_provider.dart';
import 'package:nomadledger/presentation/providers/exchange_provider.dart';

class TravelerScreen extends ConsumerStatefulWidget {
  const TravelerScreen({super.key});

  @override
  ConsumerState<TravelerScreen> createState() => _TravelerScreenState();
}

class _TravelerScreenState extends ConsumerState<TravelerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(icon: Icon(Icons.currency_exchange, size: 20), text: 'Conversor'),
            Tab(icon: Icon(Icons.map, size: 20), text: 'País'),
            Tab(icon: Icon(Icons.local_atm, size: 20), text: '¿Efectivo?'),
            Tab(icon: Icon(Icons.compare_arrows, size: 20), text: 'Dónde cambiar'),
            Tab(icon: Icon(Icons.local_offer, size: 20), text: 'Descuentos'),
            Tab(icon: Icon(Icons.translate, size: 20), text: 'Vocabulario'),
            Tab(icon: Icon(Icons.receipt_long, size: 20), text: 'Impuestos'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: const [
              _CurrencyConverterTab(),
              _CountryInfoTab(),
              _CashAdviceTab(),
              _BestExchangeTab(),
              _DiscountsTab(),
              _VocabularyTab(),
              _TaxesTab(),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _AiResultCard extends StatelessWidget {
  final AsyncValue<String> asyncValue;
  final String emptyMessage;

  const _AiResultCard({required this.asyncValue, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return asyncValue.when(
      data: (text) {
        if (text.isEmpty) {
          return Center(child: Text(emptyMessage, style: theme.textTheme.bodySmall, textAlign: TextAlign.center));
        }
        if (text == 'API_KEY_MISSING') {
          return _ApiKeyMissing();
        }
        return Card(
          margin: const EdgeInsets.all(0),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
          ),
        );
      },
      loading: () => const Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Consultando IA...', style: TextStyle(fontSize: 12)),
        ],
      )),
      error: (e, _) {
        if (e.toString().contains('API_KEY_MISSING')) return _ApiKeyMissing();
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 36),
              const SizedBox(height: 8),
              Text(e.toString().replaceAll('Exception: ', ''), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
}

class _ApiKeyMissing extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.key, size: 48, color: Colors.orange),
        const SizedBox(height: 12),
        const Text('API Key no configurada', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('Ve a Ajustes → Educación Financiera IA\ny configura tu key de Gemini.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
      ],
    ),
  );
}

// ─── Tab 1: Currency converter ────────────────────────────────────────────────

class _CurrencyConverterTab extends ConsumerStatefulWidget {
  const _CurrencyConverterTab();

  @override
  ConsumerState<_CurrencyConverterTab> createState() => _CurrencyConverterTabState();
}

class _CurrencyConverterTabState extends ConsumerState<_CurrencyConverterTab> {
  final _amountCtrl = TextEditingController();
  String _from = 'USD';
  String _to = 'EUR';
  double _result = 0;
  bool _converted = false;

  @override
  void dispose() { _amountCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratesAsync = ref.watch(exchangeRatesProvider(_from));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.currency_exchange, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text('Conversor de Moneda', style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          decoration: const InputDecoration(labelText: 'Monto', isDense: true),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 110,
                        child: DropdownButtonFormField<String>(
                          initialValue: _from,
                          isDense: true,
                          items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text('${CurrencyConfig.symbolOf(c)} $c'))).toList(),
                          onChanged: (v) => setState(() { _from = v!; _converted = false; }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: IconButton.filled(
                      onPressed: () => setState(() { final tmp = _from; _from = _to; _to = tmp; _converted = false; }),
                      icon: const Icon(Icons.swap_vert),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _converted
                            ? Text(
                                '${CurrencyConfig.symbolOf(_to)} ${_result.toStringAsFixed(4)}',
                                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                              )
                            : Text('Resultado aquí', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ),
                      SizedBox(
                        width: 110,
                        child: DropdownButtonFormField<String>(
                          initialValue: _to,
                          isDense: true,
                          items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text('${CurrencyConfig.symbolOf(c)} $c'))).toList(),
                          onChanged: (v) => setState(() { _to = v!; _converted = false; }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ratesAsync.when(
                    data: (r) {
                      final ago = DateTime.now().difference(r.lastUpdated);
                      return Text('Tasa actualizada: ${ago.inMinutes < 1 ? 'Ahora' : '${ago.inMinutes} min'}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant));
                    },
                    loading: () => const LinearProgressIndicator(minHeight: 2),
                    error: (_, _) => const Text('Sin conexión — usando caché', style: TextStyle(color: Colors.orange, fontSize: 12)),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      final amount = double.tryParse(_amountCtrl.text);
                      if (amount == null || amount <= 0) return;
                      final rates = ref.read(exchangeRatesProvider(_from)).asData?.value;
                      if (rates == null) return;
                      setState(() { _result = rates.convert(amount, _from, _to); _converted = true; });
                    },
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Convertir'),
                  ),
                ],
              ),
            ),
          ),
          if (_converted && ratesAsync.asData != null) ...[
            const SizedBox(height: 12),
            _QuickConversionsCard(base: _from, target: _to, rates: ratesAsync.asData!.value),
          ],
        ],
      ),
    );
  }
}

class _QuickConversionsCard extends StatelessWidget {
  final String base;
  final String target;
  final dynamic rates;

  const _QuickConversionsCard({required this.base, required this.target, required this.rates});

  @override
  Widget build(BuildContext context) {
    final amounts = [1.0, 5.0, 10.0, 20.0, 50.0, 100.0];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tabla rápida $base → $target', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...amounts.map((a) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Text('${CurrencyConfig.symbolOf(base)} ${a.toStringAsFixed(0)} $base', style: const TextStyle(fontSize: 13)),
                  const Spacer(),
                  Text(
                    '= ${CurrencyConfig.symbolOf(target)} ${rates.convert(a, base, target).toStringAsFixed(2)} $target',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}

// ─── Tab 2: Country info ──────────────────────────────────────────────────────

class _CountryInfoTab extends ConsumerStatefulWidget {
  const _CountryInfoTab();

  @override
  ConsumerState<_CountryInfoTab> createState() => _CountryInfoTabState();
}

class _CountryInfoTabState extends ConsumerState<_CountryInfoTab> {
  final _searchCtrl = TextEditingController();
  String _searchedQuery = '';

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final countryAsync = ref.watch(countryInfoProvider(_searchedQuery));
    final profileAsync = _searchedQuery.isNotEmpty
        ? ref.watch(countryFinancialProfileProvider(_searchedQuery))
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _SearchRow(
            ctrl: _searchCtrl,
            hint: 'País o ciudad (ej: Tailandia)',
            onSearch: (v) => setState(() { _searchedQuery = v; }),
          ),
          const SizedBox(height: 16),
          if (_searchedQuery.isEmpty)
            const Center(child: Text('Escribe un país para ver su perfil completo', style: TextStyle(fontSize: 12)))
          else ...[
            countryAsync.when(
              data: (info) {
                if (info == null) return const Text('País no encontrado');
                return _CountryBasicCard(info: info);
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            if (profileAsync != null) ...[
              Text('Perfil Financiero', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                height: 400,
                child: _AiResultCard(asyncValue: profileAsync, emptyMessage: ''),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _CountryBasicCard extends StatelessWidget {
  final dynamic info;
  const _CountryBasicCard({required this.info});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (info.flagUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(info.flagUrl, height: 80, width: double.infinity, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink()),
              ),
            const SizedBox(height: 12),
            Text(info.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _InfoRow(label: 'Capital', value: info.capital),
            _InfoRow(label: 'Región', value: info.region),
            _InfoRow(label: 'Moneda', value: '${info.currencyCode} — ${info.currencyName}'),
            _InfoRow(label: 'Idioma(s)', value: info.languages.join(', ')),
            _InfoRow(label: 'Huso horario', value: info.timezones.first),
            _InfoRow(label: 'Población', value: NumberFormat.compact(locale: 'es').format(info.population)),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600))),
          Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

// ─── Tab 3: Cash advice ────────────────────────────────────────────────────────

class _CashAdviceTab extends ConsumerStatefulWidget {
  const _CashAdviceTab();

  @override
  ConsumerState<_CashAdviceTab> createState() => _CashAdviceTabState();
}

class _CashAdviceTabState extends ConsumerState<_CashAdviceTab> {
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  String _city = '';
  String _country = '';

  @override
  void dispose() { _cityCtrl.dispose(); _countryCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final param = _city.isNotEmpty && _country.isNotEmpty
        ? CityCountryParam(_city, _country)
        : null;
    final adviceAsync = param != null ? ref.watch(cashAdviceProvider(param)) : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.local_atm, color: Colors.green),
                    const SizedBox(width: 8),
                    const Text('¿Necesito efectivo?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Ingresa tu destino y te digo si necesitas llevar efectivo, dónde cambiarlo y cuánto.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(labelText: 'Ciudad', isDense: true, prefixIcon: Icon(Icons.location_city, size: 18)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _countryCtrl,
                    decoration: const InputDecoration(labelText: 'País', isDense: true, prefixIcon: Icon(Icons.flag_outlined, size: 18)),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => setState(() { _city = _cityCtrl.text.trim(); _country = _countryCtrl.text.trim(); }),
                    icon: const Icon(Icons.search),
                    label: const Text('Consultar'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (adviceAsync != null)
            SizedBox(height: 450, child: _AiResultCard(asyncValue: adviceAsync, emptyMessage: '')),
        ],
      ),
    );
  }
}

// ─── Tab 4: Best exchange ──────────────────────────────────────────────────────

class _BestExchangeTab extends ConsumerStatefulWidget {
  const _BestExchangeTab();

  @override
  ConsumerState<_BestExchangeTab> createState() => _BestExchangeTabState();
}

class _BestExchangeTabState extends ConsumerState<_BestExchangeTab> {
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  String _from = 'USD';
  String _to = 'EUR';
  ExchangeParam? _param;

  @override
  void dispose() { _cityCtrl.dispose(); _countryCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final adviceAsync = _param != null ? ref.watch(bestExchangeProvider(_param!)) : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.compare_arrows, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Text('¿Dónde conviene cambiar?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Compara banco, casa de cambio, cajero, Revolut, Wise y más en tu destino.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'Ciudad', isDense: true))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _countryCtrl, decoration: const InputDecoration(labelText: 'País', isDense: true))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _from,
                          decoration: const InputDecoration(labelText: 'Tengo', isDense: true),
                          items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) => setState(() => _from = v!),
                        ),
                      ),
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward)),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _to,
                          decoration: const InputDecoration(labelText: 'Quiero', isDense: true),
                          items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) => setState(() => _to = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => setState(() {
                      final city = _cityCtrl.text.trim();
                      final country = _countryCtrl.text.trim();
                      if (city.isNotEmpty && country.isNotEmpty) {
                        _param = ExchangeParam(city, country, _from, _to);
                      }
                    }),
                    icon: const Icon(Icons.search),
                    label: const Text('Comparar opciones'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (adviceAsync != null)
            SizedBox(height: 500, child: _AiResultCard(asyncValue: adviceAsync, emptyMessage: '')),
        ],
      ),
    );
  }
}

// ─── Tab 5: Discounts ─────────────────────────────────────────────────────────

class _DiscountsTab extends ConsumerStatefulWidget {
  const _DiscountsTab();

  @override
  ConsumerState<_DiscountsTab> createState() => _DiscountsTabState();
}

class _DiscountsTabState extends ConsumerState<_DiscountsTab> {
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  CityCountryParam? _param;

  @override
  void dispose() { _cityCtrl.dispose(); _countryCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final discountsAsync = _param != null ? ref.watch(localDiscountsProvider(_param!)) : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.local_offer, color: Colors.orange),
                    const SizedBox(width: 8),
                    const Text('Descuentos y Promos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Encuentra passes turísticos, apps locales de descuento y tips para ahorrar.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'Ciudad', isDense: true))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _countryCtrl, decoration: const InputDecoration(labelText: 'País', isDense: true))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => setState(() {
                      final city = _cityCtrl.text.trim();
                      final country = _countryCtrl.text.trim();
                      if (city.isNotEmpty && country.isNotEmpty) {
                        _param = CityCountryParam(city, country);
                      }
                    }),
                    icon: const Icon(Icons.search),
                    label: const Text('Buscar descuentos'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (discountsAsync != null)
            SizedBox(height: 500, child: _AiResultCard(asyncValue: discountsAsync, emptyMessage: '')),
        ],
      ),
    );
  }
}

// ─── Tab 6: Vocabulary ────────────────────────────────────────────────────────

class _VocabularyTab extends ConsumerStatefulWidget {
  const _VocabularyTab();

  @override
  ConsumerState<_VocabularyTab> createState() => _VocabularyTabState();
}

class _VocabularyTabState extends ConsumerState<_VocabularyTab> {
  final _ctrl = TextEditingController();
  String _country = '';

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final vocabAsync = _country.isNotEmpty ? ref.watch(basicVocabularyProvider(_country)) : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.translate, color: Colors.purple),
                    const SizedBox(width: 8),
                    const Text('Vocabulario Esencial', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Frases de dinero, pagos y emergencias con pronunciación para hispanohablantes.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  _SearchRow(ctrl: _ctrl, hint: 'País (ej: Japón)', onSearch: (v) => setState(() => _country = v)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (vocabAsync != null)
            SizedBox(height: 550, child: _AiResultCard(asyncValue: vocabAsync, emptyMessage: '')),
        ],
      ),
    );
  }
}

// ─── Tab 7: Taxes ─────────────────────────────────────────────────────────────

class _TaxesTab extends ConsumerStatefulWidget {
  const _TaxesTab();

  @override
  ConsumerState<_TaxesTab> createState() => _TaxesTabState();
}

class _TaxesTabState extends ConsumerState<_TaxesTab> {
  final _ctrl = TextEditingController();
  String _country = '';

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final taxAsync = _country.isNotEmpty ? ref.watch(taxesForTravelersProvider(_country)) : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.receipt_long, color: Colors.teal),
                    const SizedBox(width: 8),
                    const Text('Impuestos al Viajar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('IVA, tax refund, impuesto de salida, visas de nómada digital y declaración de efectivo.', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 12),
                  _SearchRow(ctrl: _ctrl, hint: 'País (ej: España)', onSearch: (v) => setState(() => _country = v)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (taxAsync != null)
            SizedBox(height: 550, child: _AiResultCard(asyncValue: taxAsync, emptyMessage: '')),
        ],
      ),
    );
  }
}

// ─── Shared search row ────────────────────────────────────────────────────────

class _SearchRow extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final ValueChanged<String> onSearch;

  const _SearchRow({required this.ctrl, required this.hint, required this.onSearch});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: ctrl,
          decoration: InputDecoration(labelText: hint, isDense: true, prefixIcon: const Icon(Icons.search, size: 18)),
          onSubmitted: (v) => onSearch(v.trim()),
          textInputAction: TextInputAction.search,
        ),
      ),
      const SizedBox(width: 8),
      FilledButton.tonal(
        onPressed: () => onSearch(ctrl.text.trim()),
        child: const Text('Ir'),
      ),
    ],
  );
}
