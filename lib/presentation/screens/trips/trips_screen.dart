import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/data/datasources/local/trip_datasource.dart';
import 'package:nomadledger/data/models/trip_model.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';
import 'package:nomadledger/presentation/providers/ai_insights_provider.dart';
import 'package:nomadledger/presentation/providers/trip_provider.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsync = ref.watch(tripListProvider);
    final activeAsync = ref.watch(activeTripProvider);
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTripForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo viaje'),
      ),
      body: tripsAsync.when(
        data: (trips) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            // Active trip banner
            activeAsync.when(
              data: (active) => active != null
                  ? _ActiveTripBanner(trip: active, ref: ref)
                  : const SizedBox.shrink(),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            if (trips.isEmpty)
              _EmptyState(onAdd: () => _showTripForm(context, ref))
            else ...[
              const SizedBox(height: 8),
              Text('Historial de viajes',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...trips.map((t) => _TripCard(
                    trip: t,
                    onTap: () => _showTripDetail(context, ref, t),
                    onEdit: () => _showTripForm(context, ref, trip: t),
                  )),
            ],
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showTripForm(BuildContext context, WidgetRef ref, {TripModel? trip}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _TripFormSheet(trip: trip, ref: ref),
    );
  }

  void _showTripDetail(BuildContext context, WidgetRef ref, TripModel trip) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TripDetailScreen(trip: trip)),
    );
  }
}

// ─── Active trip banner ───────────────────────────────────────────────────────

class _ActiveTripBanner extends StatelessWidget {
  final TripModel trip;
  final WidgetRef ref;
  const _ActiveTripBanner({required this.trip, required this.ref});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = trip.budgetProgress;
    final color = trip.isOverBudget
        ? Colors.red
        : progress > 0.8
            ? Colors.orange
            : Colors.green;

    return Card(
      color: theme.colorScheme.primaryContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.flight_takeoff, size: 18),
              const SizedBox(width: 8),
              Text('Viaje activo',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  await TripDatasource().deactivateAll();
                  ref.invalidate(tripListProvider);
                  ref.invalidate(activeTripProvider);
                },
                child: const Text('Finalizar'),
              ),
            ]),
            Text(trip.name,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text('${trip.destination}, ${trip.country}',
                style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Gastado',
                      style: theme.textTheme.bodySmall),
                  Text('\$${trip.spentAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                          fontSize: 16)),
                ]),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Presupuesto',
                      style: theme.textTheme.bodySmall),
                  Text('\$${trip.budgetAmount.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
              ),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor:
                    theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.2),
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Día ${trip.durationDays} · Promedio \$${trip.dailyAverage.toStringAsFixed(2)}/día',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Trip card ────────────────────────────────────────────────────────────────

class _TripCard extends StatelessWidget {
  final TripModel trip;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  const _TripCard(
      {required this.trip, required this.onTap, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fmt = DateFormat('dd/MM/yy');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: trip.isActive
              ? Colors.green.withValues(alpha: 0.15)
              : theme.colorScheme.primaryContainer,
          child: Icon(
            trip.isActive ? Icons.flight_takeoff : Icons.flight_land,
            size: 20,
            color: trip.isActive
                ? Colors.green
                : theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(trip.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${trip.destination}, ${trip.country}'),
            Text(
              '${fmt.format(trip.startDate)} → ${trip.endDate != null ? fmt.format(trip.endDate!) : 'Hoy'} · ${trip.durationDays} días',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('\$${trip.spentAmount.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('de \$${trip.budgetAmount.toStringAsFixed(0)}',
                style: theme.textTheme.bodySmall),
          ],
        ),
        onTap: onTap,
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
              Icon(Icons.flight_outlined,
                  size: 80,
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.3)),
              const SizedBox(height: 16),
              const Text('Sin viajes registrados',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text(
                'Activa el "Modo Viaje" para trackear todos tus gastos del viaje con presupuesto y análisis al final.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text('Crear viaje')),
            ],
          ),
        ),
      );
}

// ─── Trip form ────────────────────────────────────────────────────────────────

class _TripFormSheet extends StatefulWidget {
  final TripModel? trip;
  final WidgetRef ref;
  const _TripFormSheet({this.trip, required this.ref});

  @override
  State<_TripFormSheet> createState() => _TripFormSheetState();
}

class _TripFormSheetState extends State<_TripFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _destCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _budgetCtrl;
  late DateTime _startDate;
  DateTime? _endDate;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _destCtrl = TextEditingController(text: t?.destination ?? '');
    _countryCtrl = TextEditingController(text: t?.country ?? '');
    _budgetCtrl =
        TextEditingController(text: t?.budgetAmount.toString() ?? '');
    _startDate = t?.startDate ?? DateTime.now();
    _endDate = t?.endDate;
    _isActive = t?.isActive ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _destCtrl.dispose();
    _countryCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.trip != null;
    return Padding(
      padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Text(isEditing ? 'Editar viaje' : 'Nuevo viaje',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      await TripDatasource().delete(widget.trip!.id!);
                      widget.ref.invalidate(tripListProvider);
                      widget.ref.invalidate(activeTripProvider);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
              ]),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nombre del viaje', isDense: true),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _destCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Ciudad/Destino', isDense: true),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Requerido' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _countryCtrl,
                    decoration: const InputDecoration(
                        labelText: 'País', isDense: true),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Requerido' : null,
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              TextFormField(
                controller: _budgetCtrl,
                decoration: const InputDecoration(
                    labelText: 'Presupuesto total (\$)', isDense: true),
                keyboardType: TextInputType.number,
                validator: (v) =>
                    double.tryParse(v ?? '') == null ? 'Número válido' : null,
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035));
                      if (d != null) setState(() => _startDate = d);
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                        'Inicio: ${DateFormat('dd/MM/yy').format(_startDate)}'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: _endDate ?? DateTime.now(),
                          firstDate: _startDate,
                          lastDate: DateTime(2035));
                      if (d != null) setState(() => _endDate = d);
                    },
                    icon: const Icon(Icons.event, size: 16),
                    label: Text(_endDate != null
                        ? 'Fin: ${DateFormat('dd/MM/yy').format(_endDate!)}'
                        : 'Sin fin'),
                  ),
                ),
              ]),
              SwitchListTile(
                value: _isActive,
                contentPadding: EdgeInsets.zero,
                title: const Text('Activar modo viaje ahora'),
                subtitle: const Text(
                    'Los gastos se trackearán automáticamente'),
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _save,
                child: Text(isEditing ? 'Guardar cambios' : 'Crear viaje'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ds = TripDatasource();
    final model = TripModel(
      id: widget.trip?.id,
      name: _nameCtrl.text.trim(),
      destination: _destCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      startDate: _startDate,
      endDate: _endDate,
      budgetAmount: double.parse(_budgetCtrl.text),
      isActive: _isActive,
    );
    if (widget.trip == null) {
      await ds.insert(model);
    } else {
      await ds.update(model);
    }
    widget.ref.invalidate(tripListProvider);
    widget.ref.invalidate(activeTripProvider);
    if (mounted) Navigator.pop(context);
  }
}

// ─── Trip detail screen ───────────────────────────────────────────────────────

class TripDetailScreen extends ConsumerWidget {
  final TripModel trip;
  const TripDetailScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryAsync = ref.watch(tripSpendingByCategoryProvider(trip));
    final theme = Theme.of(context);
    final fmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: Text(trip.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${trip.destination}, ${trip.country}',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                        '${fmt.format(trip.startDate)} → ${trip.endDate != null ? fmt.format(trip.endDate!) : 'Hoy'} · ${trip.durationDays} días'),
                    const SizedBox(height: 16),
                    Row(children: [
                      _StatBox(
                          label: 'Presupuesto',
                          value: '\$${trip.budgetAmount.toStringAsFixed(2)}',
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      _StatBox(
                          label: 'Gastado',
                          value: '\$${trip.spentAmount.toStringAsFixed(2)}',
                          color: trip.isOverBudget ? Colors.red : Colors.green),
                      const SizedBox(width: 12),
                      _StatBox(
                          label: 'Por día',
                          value: '\$${trip.dailyAverage.toStringAsFixed(2)}',
                          color: Colors.orange),
                    ]),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: trip.budgetProgress,
                        minHeight: 10,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color:
                            trip.isOverBudget ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Category pie chart
            categoryAsync.when(
              data: (cats) => cats.isEmpty
                  ? const SizedBox.shrink()
                  : Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Gastos por categoría',
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 180,
                              child: Row(children: [
                                Expanded(
                                  child: PieChart(PieChartData(
                                    sections: _buildPie(cats),
                                    sectionsSpace: 2,
                                    centerSpaceRadius: 28,
                                  )),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: _PieLegend(data: cats)),
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            // AI summary
            _TripAiSummary(trip: trip),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPie(Map<String, double> cats) {
    final colors = [
      Colors.blue, Colors.red, Colors.orange, Colors.green,
      Colors.purple, Colors.teal, Colors.amber, Colors.indigo
    ];
    final total = cats.values.fold(0.0, (a, b) => a + b);
    return cats.entries.toList().asMap().entries.map((e) {
      final pct = total > 0 ? e.value.value / total * 100 : 0.0;
      return PieChartSectionData(
        value: e.value.value,
        color: colors[e.key % colors.length],
        radius: 40,
        title: '${pct.toStringAsFixed(0)}%',
        titleStyle: const TextStyle(
            fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatBox(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(value,
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: color, fontSize: 14),
                  textAlign: TextAlign.center),
              Text(label,
                  style: const TextStyle(fontSize: 11),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _PieLegend extends StatelessWidget {
  final Map<String, double> data;
  const _PieLegend({required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.blue, Colors.red, Colors.orange, Colors.green,
      Colors.purple, Colors.teal, Colors.amber, Colors.indigo
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.entries.toList().asMap().entries.map((e) {
        final color = colors[e.key % colors.length];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Expanded(
                child: Text(
                    '${e.value.key}: \$${e.value.value.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 11),
                    overflow: TextOverflow.ellipsis)),
          ]),
        );
      }).toList(),
    );
  }
}

class _TripAiSummary extends ConsumerWidget {
  final TripModel trip;
  const _TripAiSummary({required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(Icons.auto_awesome,
                  color: theme.colorScheme.primary, size: 18),
              const SizedBox(width: 8),
              Text('Análisis IA del viaje',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            _TripAiButton(trip: trip),
          ],
        ),
      ),
    );
  }
}

class _TripAiButton extends ConsumerStatefulWidget {
  final TripModel trip;
  const _TripAiButton({required this.trip});

  @override
  ConsumerState<_TripAiButton> createState() => _TripAiButtonState();
}

class _TripAiButtonState extends ConsumerState<_TripAiButton> {
  String? _analysis;
  bool _loading = false;

  Future<void> _analyze() async {
    setState(() => _loading = true);
    try {
      final svc = ref.read(aiInsightsServiceProvider);
      final apiKey =
          await ref.read(geminiServiceProvider).getApiKey() ?? '';
      if (apiKey.isEmpty) {
        setState(() {
          _analysis = 'Configura tu API Key de Gemini en Ajustes.';
          _loading = false;
        });
        return;
      }
      final catAsync = ref
          .read(tripSpendingByCategoryProvider(widget.trip));
      final cats = catAsync.asData?.value ?? {};
      final result = await svc.getTripSummary(
        tripName: widget.trip.name,
        destination: widget.trip.destination,
        budget: widget.trip.budgetAmount,
        spent: widget.trip.spentAmount,
        durationDays: widget.trip.durationDays,
        spentByCategory: cats,
        apiKey: apiKey,
      );
      setState(() {
        _analysis = result;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _analysis = 'Error: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_analysis != null) {
      return SelectableText(_analysis!,
          style: const TextStyle(height: 1.5, fontSize: 13));
    }
    return FilledButton.tonal(
      onPressed: _loading ? null : _analyze,
      child: _loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const Text('Generar análisis del viaje'),
    );
  }
}
