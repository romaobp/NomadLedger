import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/core/services/notification_service.dart';
import 'package:nomadledger/data/datasources/local/financial_goal_datasource.dart';
import 'package:nomadledger/data/models/financial_goal_model.dart';
import 'package:nomadledger/presentation/providers/goal_provider.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Metas Financieras')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nueva meta'),
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) return _EmptyState(onAdd: () => _showForm(context, ref));
          final active = goals.where((g) => !g.isCompleted).toList();
          final completed = goals.where((g) => g.isCompleted).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              if (active.isNotEmpty) ...[
                Text('En progreso', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...active.map((g) => _GoalCard(goal: g, ref: ref, onTap: () => _showForm(context, ref, goal: g))),
              ],
              if (completed.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Completadas 🎉', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...completed.map((g) => _GoalCard(goal: g, ref: ref, onTap: () => _showForm(context, ref, goal: g))),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref, {FinancialGoalModel? goal}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _GoalFormSheet(goal: goal, ref: ref),
    );
  }
}

// ─── Goal card ────────────────────────────────────────────────────────────────

class _GoalCard extends StatelessWidget {
  final FinancialGoalModel goal;
  final WidgetRef ref;
  final VoidCallback onTap;
  const _GoalCard({required this.goal, required this.ref, required this.onTap});

  static const _categoryIcons = {
    'ahorro': Icons.savings,
    'viaje': Icons.flight,
    'emergencia': Icons.shield,
    'inversion': Icons.trending_up,
    'deuda': Icons.credit_card,
    'otro': Icons.flag,
  };

  static const _categoryColors = {
    'ahorro': Colors.blue,
    'viaje': Colors.orange,
    'emergencia': Colors.red,
    'inversion': Colors.green,
    'deuda': Colors.purple,
    'otro': Colors.teal,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _categoryColors[goal.category] ?? Colors.blue;
    final icon = _categoryIcons[goal.category] ?? Icons.flag;
    final pct = (goal.progress * 100).toStringAsFixed(1);
    final daysLeft = goal.daysLeft;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
                if (goal.isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: const Text('✓ Lograda', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                  )
                else
                  Text('$pct%', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: goal.progress,
                          minHeight: 8,
                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          color: goal.isAchieved ? Colors.green : color,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '\$${goal.currentAmount.toStringAsFixed(2)} de \$${goal.targetAmount.toStringAsFixed(2)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Mini donut
                SizedBox(
                  width: 50,
                  height: 50,
                  child: PieChart(PieChartData(
                    sections: [
                      PieChartSectionData(value: goal.progress, color: color, radius: 10, title: ''),
                      PieChartSectionData(value: 1 - goal.progress, color: theme.colorScheme.surfaceContainerHighest, radius: 10, title: ''),
                    ],
                    centerSpaceRadius: 15,
                    sectionsSpace: 0,
                  )),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                if (daysLeft != null)
                  Text(
                    daysLeft > 0 ? '⏰ $daysLeft días restantes' : '⚠️ Plazo vencido',
                    style: TextStyle(
                      fontSize: 12,
                      color: daysLeft <= 30 ? Colors.red : theme.colorScheme.onSurfaceVariant,
                      fontWeight: daysLeft <= 30 ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                const Spacer(),
                if (!goal.isCompleted && goal.monthlyNeeded > 0)
                  Text(
                    'Necesitas \$${goal.monthlyNeeded.toStringAsFixed(0)}/mes',
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
              ]),
              // Quick add progress button
              if (!goal.isCompleted) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _showAddProgress(context, goal),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Registrar avance', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 32),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showAddProgress(BuildContext context, FinancialGoalModel goal) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Agregar a "${goal.name}"'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Monto a agregar (\$)', isDense: true),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(ctrl.text);
              if (amount == null || amount <= 0) return;
              final ds = FinancialGoalDatasource();
              final newAmount = (goal.currentAmount + amount).clamp(0, goal.targetAmount).toDouble();
              final updated = goal.copyWith(
                currentAmount: newAmount,
                isCompleted: newAmount >= goal.targetAmount,
              );
              await ds.update(updated);
              if (updated.isCompleted) {
                await NotificationService().showGoalAchieved(goal.name);
              }
              ref.invalidate(goalListProvider);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Agregar'),
          ),
        ],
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
          Icon(Icons.flag_outlined, size: 80, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text('Sin metas aún', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Define metas financieras (ahorro, viaje, emergencia) y la app te dice cuánto necesitas ahorrar por mes.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
          const SizedBox(height: 24),
          FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Crear meta')),
        ],
      ),
    ),
  );
}

// ─── Goal form ────────────────────────────────────────────────────────────────

class _GoalFormSheet extends StatefulWidget {
  final FinancialGoalModel? goal;
  final WidgetRef ref;
  const _GoalFormSheet({this.goal, required this.ref});

  @override
  State<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<_GoalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _currentCtrl;
  late final TextEditingController _notesCtrl;
  late String _category;
  DateTime? _deadline;

  static const _categories = ['ahorro', 'viaje', 'emergencia', 'inversion', 'deuda', 'otro'];

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _nameCtrl = TextEditingController(text: g?.name ?? '');
    _targetCtrl = TextEditingController(text: g?.targetAmount.toString() ?? '');
    _currentCtrl = TextEditingController(text: g?.currentAmount.toString() ?? '0');
    _notesCtrl = TextEditingController(text: g?.notes ?? '');
    _category = g?.category ?? 'ahorro';
    _deadline = g?.deadline;
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _targetCtrl.dispose(); _currentCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.goal != null;
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Text(isEditing ? 'Editar meta' : 'Nueva meta financiera',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      await FinancialGoalDatasource().delete(widget.goal!.id!);
                      widget.ref.invalidate(goalListProvider);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
              ]),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre de la meta', isDense: true),
                validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c[0].toUpperCase() + c.substring(1)))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextFormField(
                  controller: _targetCtrl,
                  decoration: const InputDecoration(labelText: 'Meta (\$)', isDense: true),
                  keyboardType: TextInputType.number,
                  validator: (v) => double.tryParse(v ?? '') == null ? 'Número' : null,
                )),
                const SizedBox(width: 10),
                Expanded(child: TextFormField(
                  controller: _currentCtrl,
                  decoration: const InputDecoration(labelText: 'Ya tengo (\$)', isDense: true),
                  keyboardType: TextInputType.number,
                  validator: (v) => double.tryParse(v ?? '') == null ? 'Número' : null,
                )),
              ]),
              const SizedBox(height: 10),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Notas (opcional)', isDense: true),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context, initialDate: _deadline ?? DateTime.now().add(const Duration(days: 180)),
                    firstDate: DateTime.now(), lastDate: DateTime(2040),
                  );
                  if (d != null) setState(() => _deadline = d);
                },
                icon: const Icon(Icons.event, size: 16),
                label: Text(_deadline != null
                    ? 'Fecha límite: ${DateFormat('dd/MM/yyyy').format(_deadline!)}'
                    : 'Sin fecha límite (opcional)'),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _save, child: Text(isEditing ? 'Guardar cambios' : 'Crear meta')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ds = FinancialGoalDatasource();
    final current = double.parse(_currentCtrl.text);
    final target = double.parse(_targetCtrl.text);
    final model = FinancialGoalModel(
      id: widget.goal?.id,
      name: _nameCtrl.text.trim(),
      targetAmount: target,
      currentAmount: current,
      category: _category,
      deadline: _deadline,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      isCompleted: current >= target,
    );
    if (widget.goal == null) {
      await ds.insert(model);
    } else {
      await ds.update(model);
    }
    widget.ref.invalidate(goalListProvider);
    if (mounted) Navigator.pop(context);
  }
}
