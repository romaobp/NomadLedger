import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/data/datasources/local/budget_datasource.dart';
import 'package:nomadledger/data/models/budget_model.dart';
import 'package:nomadledger/presentation/providers/budget_provider.dart';
import 'package:nomadledger/presentation/screens/budget/widgets/ai_budget_suggestion_dialog.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsAsync = ref.watch(budgetListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Presupuestos')),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'ai_suggest',
            backgroundColor: Colors.purple,
            foregroundColor: Colors.white,
            onPressed: () => _showAiSuggestion(context, ref),
            child: const Icon(Icons.auto_awesome),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.extended(
            heroTag: 'new_budget',
            onPressed: () => _showForm(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Nuevo'),
          ),
        ],
      ),
      body: budgetsAsync.when(
        data: (budgets) {
          if (budgets.isEmpty) {
            return _EmptyState(onAdd: () => _showForm(context, ref));
          }
          final totalBudgeted = budgets.fold(0.0, (s, b) => s + b.budgetedAmount);
          final totalSpent = budgets.fold(0.0, (s, b) => s + b.spentAmount);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              _SummaryCard(
                totalBudgeted: totalBudgeted,
                totalSpent: totalSpent,
                budgets: budgets,
                theme: theme,
              ),
              const SizedBox(height: 16),
              Text('Categorías', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...budgets.map((b) => _BudgetCard(
                    budget: b,
                    onEdit: () => _showForm(context, ref, budget: b),
                  )),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref, {BudgetModel? budget}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _BudgetFormSheet(budget: budget, ref: ref),
    );
  }

  void _showAiSuggestion(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => const AiBudgetSuggestionDialog(),
    );
  }
}

// ─── Summary card ─────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final double totalBudgeted;
  final double totalSpent;
  final List<BudgetModel> budgets;
  final ThemeData theme;

  const _SummaryCard({
    required this.totalBudgeted,
    required this.totalSpent,
    required this.budgets,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = totalBudgeted - totalSpent;
    final progress = totalBudgeted > 0 ? (totalSpent / totalBudgeted).clamp(0.0, 1.0) : 0.0;
    final overBudget = totalSpent > totalBudgeted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resumen Global', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 140,
                    child: PieChart(
                      PieChartData(
                        sections: _buildSections(budgets),
                        sectionsSpace: 2,
                        centerSpaceRadius: 32,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Stat(label: 'Presupuestado', value: '\$${totalBudgeted.toStringAsFixed(2)}', color: theme.colorScheme.primary),
                      const SizedBox(height: 8),
                      _Stat(label: 'Gastado', value: '\$${totalSpent.toStringAsFixed(2)}', color: Colors.red),
                      const SizedBox(height: 8),
                      _Stat(
                        label: overBudget ? 'Excedido' : 'Disponible',
                        value: '\$${remaining.abs().toStringAsFixed(2)}',
                        color: overBudget ? Colors.red : Colors.green,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: overBudget ? Colors.red : Colors.green,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(progress * 100).toStringAsFixed(1)}% del presupuesto utilizado',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildSections(List<BudgetModel> budgets) {
    final colors = [Colors.blue, Colors.red, Colors.orange, Colors.green, Colors.purple, Colors.teal, Colors.amber, Colors.indigo];
    return budgets.asMap().entries.map((e) {
      final b = e.value;
      final color = colors[e.key % colors.length];
      return PieChartSectionData(
        value: b.budgetedAmount,
        color: color,
        radius: 40,
        title: b.category.length > 6 ? '${b.category.substring(0, 6)}.' : b.category,
        titleStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
        ],
      );
}

// ─── Budget card ──────────────────────────────────────────────────────────────

class _BudgetCard extends StatelessWidget {
  final BudgetModel budget;
  final VoidCallback onEdit;

  const _BudgetCard({required this.budget, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (budget.progress * 100).toStringAsFixed(1);
    final color = budget.isOverBudget
        ? Colors.red
        : budget.progress > 0.8
            ? Colors.orange
            : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(budget.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      budget.isOverBudget ? 'Excedido' : '$pct%',
                      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${budget.category} · ${budget.period}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: budget.progress,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: color,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'Gastado: \$${budget.spentAmount.toStringAsFixed(2)}',
                    style: TextStyle(fontSize: 12, color: Colors.red[700]),
                  ),
                  const Spacer(),
                  Text(
                    'De: \$${budget.budgetedAmount.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              if (budget.isOverBudget)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 14, color: Colors.red[700]),
                      const SizedBox(width: 4),
                      Text(
                        'Excedido por \$${(budget.spentAmount - budget.budgetedAmount).toStringAsFixed(2)}',
                        style: TextStyle(fontSize: 12, color: Colors.red[700], fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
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
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.pie_chart_outline, size: 72, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text('Sin presupuestos aún', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Crea un presupuesto por categoría\ny controla tus gastos con precisión.', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Crear presupuesto')),
        ],
      ),
    );
  }
}

// ─── Form sheet ───────────────────────────────────────────────────────────────

class _BudgetFormSheet extends StatefulWidget {
  final BudgetModel? budget;
  final WidgetRef ref;

  const _BudgetFormSheet({this.budget, required this.ref});

  @override
  State<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<_BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late String _category;
  late String _period;
  late DateTime _startDate;
  DateTime? _endDate;

  static const _categories = [
    'Alimentación', 'Transporte', 'Hospedaje', 'Entretenimiento',
    'Salud', 'Ropa', 'Seguros', 'Suscripciones', 'Trabajo', 'Inversión', 'Otro',
  ];

  static const _periods = ['mensual', 'semanal', 'anual', 'viaje'];

  @override
  void initState() {
    super.initState();
    final b = widget.budget;
    _nameCtrl = TextEditingController(text: b?.name ?? '');
    _amountCtrl = TextEditingController(text: b?.budgetedAmount.toString() ?? '');
    _category = b?.category ?? 'Alimentación';
    _period = b?.period ?? 'mensual';
    _startDate = b?.startDate ?? DateTime.now();
    _endDate = b?.endDate;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.budget != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(isEditing ? 'Editar presupuesto' : 'Nuevo presupuesto',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      await BudgetDatasource().delete(widget.budget!.id!);
                      widget.ref.invalidate(budgetListProvider);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nombre del presupuesto', isDense: true),
              validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
                    items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setState(() => _category = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _period,
                    decoration: const InputDecoration(labelText: 'Período', isDense: true),
                    items: _periods.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _period = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountCtrl,
              decoration: const InputDecoration(labelText: 'Monto presupuestado (\$)', isDense: true),
              keyboardType: TextInputType.number,
              validator: (v) => v == null || double.tryParse(v) == null ? 'Número válido' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (d != null) setState(() => _startDate = d);
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Inicio: ${DateFormat('dd/MM/yy').format(_startDate)}'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _endDate ?? DateTime.now(),
                        firstDate: _startDate,
                        lastDate: DateTime(2035),
                      );
                      if (d != null) setState(() => _endDate = d);
                    },
                    icon: const Icon(Icons.event, size: 16),
                    label: Text(_endDate != null ? 'Fin: ${DateFormat('dd/MM/yy').format(_endDate!)}' : 'Sin fin'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: Text(isEditing ? 'Guardar cambios' : 'Crear presupuesto'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ds = BudgetDatasource();
    final model = BudgetModel(
      id: widget.budget?.id,
      name: _nameCtrl.text.trim(),
      category: _category,
      budgetedAmount: double.parse(_amountCtrl.text),
      period: _period,
      startDate: _startDate,
      endDate: _endDate,
    );
    if (widget.budget == null) {
      await ds.insert(model);
    } else {
      await ds.update(model);
    }
    widget.ref.invalidate(budgetListProvider);
    if (mounted) Navigator.pop(context);
  }
}
