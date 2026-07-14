import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/currency_config.dart';
import 'package:nomadledger/presentation/providers/exchange_provider.dart';

class TipCalculatorScreen extends ConsumerStatefulWidget {
  const TipCalculatorScreen({super.key});

  @override
  ConsumerState<TipCalculatorScreen> createState() => _TipCalculatorScreenState();
}

class _TipCalculatorScreenState extends ConsumerState<TipCalculatorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  // Tip tab
  final _billCtrl = TextEditingController();
  double _tipPct = 15;
  int _people = 1;
  String _billCurrency = 'USD';
  String _convertTo = 'USD';

  // Split tab
  final _totalCtrl = TextEditingController();
  int _splitPeople = 2;
  String _splitCurrency = 'USD';

  // Country presets
  static const _countryTips = {
    '🇺🇸 USA': 18.0,
    '🇬🇧 UK': 12.5,
    '🇪🇸 España': 5.0,
    '🇲🇽 México': 10.0,
    '🇦🇷 Argentina': 10.0,
    '🇯🇵 Japón': 0.0,
    '🇹🇭 Tailandia': 10.0,
    '🇮🇹 Italia': 5.0,
    '🇫🇷 Francia': 5.0,
    '🇧🇷 Brasil': 10.0,
  };

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _billCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculadora de Propinas'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.calculate), text: 'Propina'),
            Tab(icon: Icon(Icons.group), text: 'Dividir cuenta'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildTipTab(theme),
          _buildSplitTab(theme),
        ],
      ),
    );
  }

  Widget _buildTipTab(ThemeData theme) {
    final bill = double.tryParse(_billCtrl.text) ?? 0;
    final tipAmount = bill * (_tipPct / 100);
    final totalPerPerson = (bill + tipAmount) / _people;
    final tipPerPerson = tipAmount / _people;
    final ratesAsync = ref.watch(exchangeRatesProvider(_billCurrency));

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
                  Text('Cuenta', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _billCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Monto de la cuenta', isDense: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 100,
                      child: DropdownButton<String>(
                        value: _billCurrency,
                        isDense: true,
                        items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _billCurrency = v!),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Text('Propina: ${_tipPct.toStringAsFixed(0)}%',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Slider(
                    value: _tipPct,
                    min: 0,
                    max: 30,
                    divisions: 30,
                    label: '${_tipPct.toStringAsFixed(0)}%',
                    onChanged: (v) => setState(() => _tipPct = v),
                  ),
                  // Country presets
                  Wrap(
                    spacing: 6,
                    children: _countryTips.entries.map((e) => ActionChip(
                      label: Text(e.key, style: const TextStyle(fontSize: 11)),
                      onPressed: () => setState(() => _tipPct = e.value),
                    )).toList(),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Text('Personas: $_people', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: _people > 1 ? () => setState(() => _people--) : null,
                    ),
                    Text('$_people', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => setState(() => _people++),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Results
          if (bill > 0)
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _ResultRow(label: 'Cuenta', value: '\$${bill.toStringAsFixed(2)} $_billCurrency'),
                  _ResultRow(label: 'Propina (${_tipPct.toStringAsFixed(0)}%)', value: '\$${tipAmount.toStringAsFixed(2)}'),
                  const Divider(),
                  _ResultRow(label: 'Total', value: '\$${(bill + tipAmount).toStringAsFixed(2)}', bold: true),
                  if (_people > 1) ...[
                    const Divider(),
                    _ResultRow(label: 'Por persona', value: '\$${totalPerPerson.toStringAsFixed(2)}', bold: true),
                    _ResultRow(label: 'Propina c/u', value: '\$${tipPerPerson.toStringAsFixed(2)}'),
                  ],
                  // Conversion
                  if (_billCurrency != _convertTo)
                    ratesAsync.when(
                      data: (rates) {
                        final converted = rates.convert(bill + tipAmount, _billCurrency, _convertTo);
                        return Column(children: [
                          const Divider(),
                          _ResultRow(
                            label: 'En $_convertTo',
                            value: '${CurrencyConfig.symbolOf(_convertTo)}${converted.toStringAsFixed(2)}',
                            bold: true,
                          ),
                        ]);
                      },
                      loading: () => const LinearProgressIndicator(minHeight: 2),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                ]),
              ),
            ),
          const SizedBox(height: 12),
          // Convert to currency
          Row(children: [
            const Text('Mostrar también en:', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<String>(
                value: _convertTo,
                isDense: true,
                items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _convertTo = v!),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSplitTab(ThemeData theme) {
    final total = double.tryParse(_totalCtrl.text) ?? 0;
    final perPerson = _splitPeople > 0 ? total / _splitPeople : 0.0;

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
                  Text('Dividir cuenta entre amigos', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _totalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Total de la cuenta', isDense: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 100,
                      child: DropdownButton<String>(
                        value: _splitCurrency,
                        isDense: true,
                        items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _splitCurrency = v!),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Text('¿Cuántas personas?', style: theme.textTheme.titleSmall),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: _splitPeople > 2 ? () => setState(() => _splitPeople--) : null,
                    ),
                    Text('$_splitPeople', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () => setState(() => _splitPeople++),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          if (total > 0) ...[
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Text('Cada persona paga', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Text(
                    '${CurrencyConfig.symbolOf(_splitCurrency)} ${perPerson.toStringAsFixed(2)}',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Text(_splitCurrency, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  // Show each person's share
                  ...List.generate(_splitPeople, (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Icon(Icons.person, size: 16, color: theme.colorScheme.onPrimaryContainer),
                      const SizedBox(width: 6),
                      Text('Persona ${i + 1}'),
                      const Spacer(),
                      Text('${CurrencyConfig.symbolOf(_splitCurrency)} ${perPerson.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ]),
                  )),
                  const Divider(),
                  _ResultRow(label: 'Total verificado',
                      value: '${CurrencyConfig.symbolOf(_splitCurrency)} ${(perPerson * _splitPeople).toStringAsFixed(2)}',
                      bold: true),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _ResultRow({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      const Spacer(),
      Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
    ]),
  );
}
