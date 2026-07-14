import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/core/services/currency_config.dart';
import 'package:nomadledger/data/datasources/local/cash_withdrawal_datasource.dart';
import 'package:nomadledger/data/models/cash_withdrawal_model.dart';
import 'package:nomadledger/presentation/providers/cash_provider.dart';

class CashTrackerScreen extends ConsumerWidget {
  const CashTrackerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cashAsync = ref.watch(cashWithdrawalsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Control de Efectivo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showWithdrawalForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Retiro'),
      ),
      body: cashAsync.when(
        data: (withdrawals) {
          if (withdrawals.isEmpty) {
            return _EmptyState(onAdd: () => _showWithdrawalForm(context, ref));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
            children: withdrawals.map((w) => _WithdrawalCard(
              withdrawal: w,
              ref: ref,
              onAddExpense: () => _showExpenseForm(context, ref, w),
            )).toList(),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showWithdrawalForm(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _WithdrawalFormSheet(ref: ref),
    );
  }

  void _showExpenseForm(BuildContext context, WidgetRef ref, CashWithdrawalModel w) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CashExpenseFormSheet(withdrawal: w, ref: ref),
    );
  }
}

// ─── Withdrawal card ──────────────────────────────────────────────────────────

class _WithdrawalCard extends StatelessWidget {
  final CashWithdrawalModel withdrawal;
  final WidgetRef ref;
  final VoidCallback onAddExpense;

  const _WithdrawalCard({required this.withdrawal, required this.ref, required this.onAddExpense});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = withdrawal.remaining;
    final progress = withdrawal.amount > 0
        ? (withdrawal.totalSpent / withdrawal.amount).clamp(0.0, 1.0)
        : 0.0;
    final symbol = CurrencyConfig.symbolOf(withdrawal.currency);
    final dateStr = DateFormat('dd/MM/yy').format(withdrawal.date);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.withValues(alpha: 0.15),
              child: const Icon(Icons.savings, color: Colors.green),
            ),
            title: Text(
              '$symbol${withdrawal.amount.toStringAsFixed(2)} ${withdrawal.currency}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dateStr),
                if (withdrawal.exchangeLocation != null)
                  Text('📍 ${withdrawal.exchangeLocation}', style: theme.textTheme.bodySmall),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Resto: $symbol${remaining.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: remaining <= 0 ? Colors.red : Colors.green,
                    fontSize: 12,
                  ),
                ),
                Text('${(progress * 100).toStringAsFixed(0)}% usado', style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: progress > 0.9 ? Colors.red : Colors.green,
              ),
            ),
          ),
          if (withdrawal.expenses.isNotEmpty) ...[
            const Divider(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gastos registrados:', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  ...withdrawal.expenses.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        const Icon(Icons.fiber_manual_record, size: 8),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${e.category}${e.description != null ? ' — ${e.description}' : ''}',
                            style: theme.textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '-$symbol${e.amount.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onAddExpense,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Registrar gasto'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Eliminar retiro'),
                        content: const Text('Se eliminarán también todos los gastos asociados.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Eliminar'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await CashWithdrawalDatasource().deleteWithdrawal(withdrawal.id!);
                      ref.invalidate(cashWithdrawalsProvider);
                    }
                  },
                ),
              ],
            ),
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
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.savings_outlined, size: 72, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
        const SizedBox(height: 16),
        const Text('Sin retiros registrados', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Registra tus retiros de efectivo\ny lleva el control de en qué lo usas.', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Registrar retiro')),
      ],
    ),
  );
}

// ─── Withdrawal form ──────────────────────────────────────────────────────────

class _WithdrawalFormSheet extends StatefulWidget {
  final WidgetRef ref;
  const _WithdrawalFormSheet({required this.ref});

  @override
  State<_WithdrawalFormSheet> createState() => _WithdrawalFormSheetState();
}

class _WithdrawalFormSheetState extends State<_WithdrawalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _currency = 'USD';
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amountCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nuevo Retiro de Efectivo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _amountCtrl,
                    decoration: const InputDecoration(labelText: 'Monto', isDense: true),
                    keyboardType: TextInputType.number,
                    validator: (v) => double.tryParse(v ?? '') == null ? 'Número válido' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency,
                    isDense: true,
                    decoration: const InputDecoration(labelText: 'Moneda', isDense: true),
                    items: CurrencyConfig.popular.take(10)
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _currency = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationCtrl,
              decoration: const InputDecoration(labelText: 'Dónde lo cambié (opcional)', isDense: true, prefixIcon: Icon(Icons.location_on_outlined, size: 18)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(labelText: 'Notas (opcional)', isDense: true),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2035));
                if (d != null) setState(() => _date = d);
              },
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text('Fecha: ${DateFormat('dd/MM/yyyy').format(_date)}'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final withdrawal = CashWithdrawalModel(
                  amount: double.parse(_amountCtrl.text),
                  currency: _currency,
                  date: _date,
                  exchangeLocation: _locationCtrl.text.trim().isEmpty ? null : _locationCtrl.text.trim(),
                  notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
                );
                await CashWithdrawalDatasource().insertWithdrawal(withdrawal);
                widget.ref.invalidate(cashWithdrawalsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Registrar retiro'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Cash expense form ────────────────────────────────────────────────────────

class _CashExpenseFormSheet extends StatefulWidget {
  final CashWithdrawalModel withdrawal;
  final WidgetRef ref;
  const _CashExpenseFormSheet({required this.withdrawal, required this.ref});

  @override
  State<_CashExpenseFormSheet> createState() => _CashExpenseFormSheetState();
}

class _CashExpenseFormSheetState extends State<_CashExpenseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'Alimentación';
  DateTime _date = DateTime.now();

  static const _categories = ['Alimentación', 'Transporte', 'Hospedaje', 'Entretenimiento', 'Salud', 'Mercado', 'Propina', 'Tour', 'Otro'];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final symbol = CurrencyConfig.symbolOf(widget.withdrawal.currency);
    final remaining = widget.withdrawal.remaining;

    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('¿En qué usaste el efectivo?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('Disponible: $symbol${remaining.toStringAsFixed(2)}', style: TextStyle(color: remaining <= 0 ? Colors.red : Colors.green, fontSize: 13)),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountCtrl,
              decoration: const InputDecoration(labelText: 'Monto gastado', isDense: true),
              keyboardType: TextInputType.number,
              validator: (v) => double.tryParse(v ?? '') == null ? 'Número válido' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)', isDense: true),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2035));
                if (d != null) setState(() => _date = d);
              },
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text('Fecha: ${DateFormat('dd/MM/yyyy').format(_date)}'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final expense = CashExpenseModel(
                  withdrawalId: widget.withdrawal.id!,
                  amount: double.parse(_amountCtrl.text),
                  category: _category,
                  description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
                  date: _date,
                );
                await CashWithdrawalDatasource().insertExpense(expense);
                widget.ref.invalidate(cashWithdrawalsProvider);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Registrar gasto'),
            ),
          ],
        ),
      ),
    );
  }
}
