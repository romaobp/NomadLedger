import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/data/models/transaction_model.dart';
import 'package:nomadledger/presentation/providers/transaction_provider.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _typeFilter = 'todas'; // 'todas', 'ingreso', 'gasto'
  String _categoryFilter = '';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _showFilters = false;

  final _categories = ['Alimentación', 'Transporte', 'Hospedaje', 'Entretenimiento', 'Salud', 'Ropa', 'Seguros', 'Suscripciones', 'Trabajo', 'Inversión', 'Otro'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<TransactionModel> _applyFilters(List<TransactionModel> items) {
    var filtered = items;

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered.where((t) => t.category.toLowerCase().contains(q) || (t.description?.toLowerCase().contains(q) ?? false)).toList();
    }

    if (_typeFilter != 'todas') {
      filtered = filtered.where((t) => t.type == _typeFilter).toList();
    }

    if (_categoryFilter.isNotEmpty) {
      filtered = filtered.where((t) => t.category == _categoryFilter).toList();
    }

    if (_startDate != null) {
      filtered = filtered.where((t) => t.date.isAfter(_startDate!.subtract(const Duration(days: 1)))).toList();
    }

    if (_endDate != null) {
      filtered = filtered.where((t) => t.date.isBefore(_endDate!.add(const Duration(days: 1)))).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Movimientos'),
        actions: [
          IconButton(
            icon: Icon(_showFilters ? Icons.filter_list_off : Icons.filter_list),
            onPressed: () => setState(() => _showFilters = !_showFilters),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context),
        child: const Icon(Icons.add),
      ),
      body: transactionsAsync.when(
        data: (transactions) {
          final filtered = _applyFilters(transactions);
          final totalIngresos = filtered.where((t) => t.type == 'ingreso').fold(0.0, (s, t) => s + t.amount);
          final totalGastos = filtered.where((t) => t.type == 'gasto').fold(0.0, (s, t) => s + t.amount);

          return Column(
            children: [
              _SearchBar(controller: _searchCtrl, onChanged: (v) => setState(() => _searchQuery = v)),
              if (_showFilters) _FilterChips(
                typeFilter: _typeFilter,
                categoryFilter: _categoryFilter,
                startDate: _startDate,
                endDate: _endDate,
                categories: _categories,
                onTypeChanged: (v) => setState(() => _typeFilter = v),
                onCategoryChanged: (v) => setState(() => _categoryFilter = v),
                onClearDate: () => setState(() { _startDate = null; _endDate = null; }),
                onPickDateRange: () => _pickDateRange(context),
              ),
              _SummaryBar(totalIngresos: totalIngresos, totalGastos: totalGastos),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.receipt_long, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                            const SizedBox(height: 12),
                            Text(transactions.isEmpty ? 'Sin movimientos aún' : 'Sin resultados', style: theme.textTheme.titleMedium),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) => _TransactionTile(
                          transaction: filtered[i],
                          onTap: () => _showForm(context, transaction: filtered[i]),
                        ),
                      ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _startDate != null && _endDate != null ? DateTimeRange(start: _startDate!, end: _endDate!) : null,
    );
    if (range != null) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
    }
  }

  void _showForm(BuildContext context, {TransactionModel? transaction}) {
    showDialog(
      context: context,
      builder: (_) => _TransactionFormDialog(
        transaction: transaction,
        ref: ref,
        categories: _categories,
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Buscar movimientos...',
          prefixIcon: const Icon(Icons.search, size: 20),
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final String typeFilter;
  final String categoryFilter;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String> categories;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onCategoryChanged;
  final VoidCallback onClearDate;
  final VoidCallback onPickDateRange;

  const _FilterChips({
    required this.typeFilter,
    required this.categoryFilter,
    required this.startDate,
    required this.endDate,
    required this.categories,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.onClearDate,
    required this.onPickDateRange,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(label: const Text('Todas'), selected: typeFilter == 'todas', onSelected: (_) => onTypeChanged('todas')),
              ChoiceChip(label: const Text('Ingresos'), selected: typeFilter == 'ingreso', onSelected: (_) => onTypeChanged('ingreso')),
              ChoiceChip(label: const Text('Gastos'), selected: typeFilter == 'gasto', onSelected: (_) => onTypeChanged('gasto')),
              if (startDate != null && endDate != null)
                Chip(
                  label: Text('${DateFormat('dd/MM').format(startDate!)} - ${DateFormat('dd/MM').format(endDate!)}', style: const TextStyle(fontSize: 11)),
                  onDeleted: onClearDate,
                  deleteIcon: const Icon(Icons.close, size: 16),
                )
              else
                ActionChip(label: const Text('Fechas', style: TextStyle(fontSize: 11)), onPressed: onPickDateRange),
            ],
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const SizedBox(width: 4),
                ...categories.map((c) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(c, style: const TextStyle(fontSize: 11)),
                        selected: categoryFilter == c,
                        onSelected: (_) => onCategoryChanged(categoryFilter == c ? '' : c),
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final double totalIngresos;
  final double totalGastos;
  const _SummaryBar({required this.totalIngresos, required this.totalGastos});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text('Ingresos: \$${totalIngresos.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 12), overflow: TextOverflow.ellipsis)),
          Expanded(child: Text('Gastos: \$${totalGastos.toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600, fontSize: 12), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback onTap;

  const _TransactionTile({required this.transaction, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'ingreso';
    final dateStr = DateFormat('dd/MM/yy').format(transaction.date);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isIncome ? Colors.green.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
          child: Icon(isIncome ? Icons.arrow_downward : Icons.arrow_upward, color: isIncome ? Colors.green : Colors.red, size: 18),
        ),
        title: Text(transaction.category, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(transaction.description ?? dateStr, style: const TextStyle(fontSize: 12)),
        trailing: Text(
          '${isIncome ? '+' : '-'}\$${transaction.amount.toStringAsFixed(2)}',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isIncome ? Colors.green : Colors.red),
        ),
        onTap: onTap,
      ),
    );
  }
}

// --- FORM DIALOG (Add / Edit) ---

class _TransactionFormDialog extends StatefulWidget {
  final TransactionModel? transaction;
  final WidgetRef ref;
  final List<String> categories;

  const _TransactionFormDialog({this.transaction, required this.ref, required this.categories});

  @override
  State<_TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<_TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _descCtrl;
  late String _type;
  late String _category;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _amountCtrl = TextEditingController(text: t?.amount.toString() ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _type = t?.type ?? 'gasto';
    _category = t?.category ?? 'Alimentación';
    _date = t?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.transaction != null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar Movimiento' : 'Nuevo Movimiento'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'gasto', label: Text('Gasto'), icon: Icon(Icons.arrow_upward)),
                  ButtonSegment(value: 'ingreso', label: Text('Ingreso'), icon: Icon(Icons.arrow_downward)),
                ],
                selected: {_type},
                onSelectionChanged: (v) => setState(() => _type = v.first),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
                items: widget.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                decoration: const InputDecoration(labelText: 'Monto', isDense: true),
                keyboardType: TextInputType.number,
                validator: (v) => v == null || double.tryParse(v) == null ? 'Número válido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Descripción (opcional)', isDense: true),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Fecha: ', style: TextStyle(fontSize: 13)),
                  TextButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(DateFormat('dd/MM/yyyy').format(_date)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (isEditing)
          TextButton.icon(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Eliminar movimiento'),
                  content: const Text('¿Estás seguro? No se puede deshacer.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                    FilledButton(onPressed: () => Navigator.pop(context, true), style: FilledButton.styleFrom(backgroundColor: Colors.red), child: const Text('Eliminar')),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await widget.ref.read(transactionRepositoryProvider).delete(widget.transaction!.id!);
                _invalidate();
                if (context.mounted) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            label: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final tx = TransactionModel(
              id: widget.transaction?.id,
              type: _type,
              category: _category,
              amount: double.parse(_amountCtrl.text),
              date: _date,
              description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            );
            final repo = widget.ref.read(transactionRepositoryProvider);
            if (isEditing) {
              await repo.update(tx);
            } else {
              await repo.insert(tx);
            }
            _invalidate();
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(isEditing ? 'Guardar' : 'Agregar'),
        ),
      ],
    );
  }

  void _invalidate() {
    widget.ref.invalidate(transactionListProvider);
    widget.ref.invalidate(totalIngresosProvider);
    widget.ref.invalidate(totalGastosProvider);
  }
}
