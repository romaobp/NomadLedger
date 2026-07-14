import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/core/services/currency_config.dart';
import 'package:nomadledger/data/datasources/local/exchange_alert_datasource.dart';
import 'package:nomadledger/data/models/exchange_alert_model.dart';
import 'package:nomadledger/presentation/providers/exchange_alert_provider.dart';
import 'package:nomadledger/presentation/providers/exchange_provider.dart';

class ExchangeAlertsScreen extends ConsumerWidget {
  const ExchangeAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(exchangeAlertListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertas de Tipo de Cambio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Verificar alertas ahora',
            onPressed: () async {
              await checkExchangeAlerts();
              ref.invalidate(exchangeAlertListProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alertas verificadas')),
                );
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nueva alerta'),
      ),
      body: alertsAsync.when(
        data: (alerts) {
          if (alerts.isEmpty) return _EmptyState(onAdd: () => _showForm(context, ref));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Icon(Icons.info_outline, size: 16, color: theme.colorScheme.onPrimaryContainer),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      'Abre la app para verificar alertas. Se notificará cuando la tasa alcance tu objetivo.',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onPrimaryContainer),
                    )),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              ...alerts.map((a) => _AlertCard(alert: a, ref: ref)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AlertFormSheet(ref: ref),
    );
  }
}

// ─── Alert card ───────────────────────────────────────────────────────────────

class _AlertCard extends ConsumerWidget {
  final ExchangeAlertModel alert;
  final WidgetRef ref;
  const _AlertCard({required this.alert, required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final theme = Theme.of(context);
    final ratesAsync = widgetRef.watch(exchangeRatesProvider(alert.fromCurrency));
    final isAbove = alert.condition == 'above';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: alert.isActive
                    ? Colors.green.withValues(alpha: 0.15)
                    : Colors.grey.withValues(alpha: 0.15),
                child: Icon(
                  alert.isActive ? Icons.notifications_active : Icons.notifications_off,
                  size: 16,
                  color: alert.isActive ? Colors.green : Colors.grey,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    '${alert.fromCurrency} → ${alert.toCurrency}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  Text(
                    '${isAbove ? 'Notificar cuando ≥' : 'Notificar cuando ≤'} ${alert.targetRate.toStringAsFixed(4)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ]),
              ),
              Switch(
                value: alert.isActive,
                onChanged: (v) async {
                  await ExchangeAlertDatasource().update(ExchangeAlertModel(
                    id: alert.id,
                    fromCurrency: alert.fromCurrency,
                    toCurrency: alert.toCurrency,
                    targetRate: alert.targetRate,
                    condition: alert.condition,
                    isActive: v,
                    lastTriggered: alert.lastTriggered,
                    createdAt: alert.createdAt,
                  ));
                  ref.invalidate(exchangeAlertListProvider);
                },
              ),
            ]),
            const SizedBox(height: 8),
            // Current rate
            ratesAsync.when(
              data: (rates) {
                final current = rates.rates[alert.toCurrency] ?? 0;
                final diff = current - alert.targetRate;
                final color = isAbove
                    ? (current >= alert.targetRate ? Colors.green : Colors.orange)
                    : (current <= alert.targetRate ? Colors.green : Colors.orange);
                return Row(children: [
                  Text('Tasa actual: ', style: theme.textTheme.bodySmall),
                  Text(current.toStringAsFixed(4),
                      style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
                  const SizedBox(width: 8),
                  Text(
                    '(${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(4)} de objetivo)',
                    style: theme.textTheme.bodySmall,
                  ),
                ]);
              },
              loading: () => const LinearProgressIndicator(minHeight: 2),
              error: (_, _) => Text('Sin conexión', style: theme.textTheme.bodySmall),
            ),
            if (alert.lastTriggered != null)
              Text(
                'Última activación: ${DateFormat('dd/MM/yy HH:mm').format(alert.lastTriggered!)}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await ExchangeAlertDatasource().delete(alert.id!);
                  ref.invalidate(exchangeAlertListProvider);
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 16),
                label: const Text('Eliminar', style: TextStyle(color: Colors.red, fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.notifications_none, size: 80, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text('Sin alertas configuradas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Configura alertas para que te notifique cuando el tipo de cambio alcance tu objetivo.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
          const SizedBox(height: 24),
          FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Nueva alerta')),
        ],
      ),
    ),
  );
}

// ─── Alert form ───────────────────────────────────────────────────────────────

class _AlertFormSheet extends StatefulWidget {
  final WidgetRef ref;
  const _AlertFormSheet({required this.ref});

  @override
  State<_AlertFormSheet> createState() => _AlertFormSheetState();
}

class _AlertFormSheetState extends State<_AlertFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _rateCtrl = TextEditingController();
  String _from = 'USD';
  String _to = 'EUR';
  String _condition = 'above';

  @override
  void dispose() { _rateCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final ratesAsync = widget.ref.watch(exchangeRatesProvider(_from));

    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nueva alerta de tipo de cambio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: DropdownButtonFormField<String>(
                initialValue: _from,
                decoration: const InputDecoration(labelText: 'Moneda base', isDense: true),
                items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _from = v!),
              )),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward)),
              Expanded(child: DropdownButtonFormField<String>(
                initialValue: _to,
                decoration: const InputDecoration(labelText: 'A moneda', isDense: true),
                items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _to = v!),
              )),
            ]),
            const SizedBox(height: 10),
            // Show current rate
            ratesAsync.when(
              data: (rates) {
                final current = rates.rates[_to] ?? 0;
                return Text('Tasa actual: ${current.toStringAsFixed(4)}',
                    style: const TextStyle(fontSize: 12, color: Colors.blue));
              },
              loading: () => const LinearProgressIndicator(minHeight: 2),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'above', label: Text('Cuando sube ≥'), icon: Icon(Icons.arrow_upward, size: 16)),
                ButtonSegment(value: 'below', label: Text('Cuando baja ≤'), icon: Icon(Icons.arrow_downward, size: 16)),
              ],
              selected: {_condition},
              onSelectionChanged: (v) => setState(() => _condition = v.first),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _rateCtrl,
              decoration: InputDecoration(
                labelText: 'Tasa objetivo (ej: 1.1200)',
                isDense: true,
                helperText: 'Notificarás cuando $_from/$_to ${_condition == 'above' ? 'supere' : 'baje de'} este valor',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => double.tryParse(v ?? '') == null ? 'Número válido' : null,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final alert = ExchangeAlertModel(
                  fromCurrency: _from,
                  toCurrency: _to,
                  targetRate: double.parse(_rateCtrl.text),
                  condition: _condition,
                );
                await ExchangeAlertDatasource().insert(alert);
                widget.ref.invalidate(exchangeAlertListProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Crear alerta'),
            ),
          ],
        ),
      ),
    );
  }
}
