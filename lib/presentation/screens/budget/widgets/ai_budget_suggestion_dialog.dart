import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/local/budget_datasource.dart';
import 'package:nomadledger/data/models/budget_model.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';
import 'package:nomadledger/presentation/providers/budget_ai_provider.dart';
import 'package:nomadledger/presentation/providers/budget_provider.dart';

/// Diálogo que muestra las sugerencias de presupuesto generadas por IA
/// y permite al usuario editarlas manualmente antes de guardarlas.
class AiBudgetSuggestionDialog extends ConsumerStatefulWidget {
  const AiBudgetSuggestionDialog({super.key});

  @override
  ConsumerState<AiBudgetSuggestionDialog> createState() => _AiBudgetSuggestionDialogState();
}

class _AiBudgetSuggestionDialogState extends ConsumerState<AiBudgetSuggestionDialog> {
  BudgetAiSuggestion? _suggestion;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSuggestion();
  }

  Future<void> _loadSuggestion() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final txRepo = TransactionRepositoryImpl();
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month, 1);
      final monthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      // Obtener ingresos del mes
      final ingresos = await txRepo.getTotalByTypeInRange('ingreso', monthStart, monthEnd);

      // Obtener gastos del mes por categoría
      final gastosCat = await txRepo.getTotalByCategoryInRange('gasto', monthStart, monthEnd);

      // Obtener transacciones recientes
      final txns = await txRepo.getAll(limit: 50);

      final input = BudgetAiInput(
        monthlyIncome: ingresos,
        lastMonthExpenses: gastosCat,
        recentTransactions: txns,
      );

      final suggestion = await ref.read(budgetAiProvider(input).future);
      setState(() {
        _suggestion = suggestion;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.purple, size: 22),
          const SizedBox(width: 8),
          const Text('Sugerencia IA'),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: _buildContent(theme),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        if (_suggestion != null && _suggestion!.budgets.isNotEmpty)
          FilledButton.icon(
            onPressed: _saveAllBudgets,
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Guardar todos'),
          ),
      ],
    );
  }

  Widget _buildContent(ThemeData theme) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Analizando tus finanzas...', style: TextStyle(fontSize: 13)),
              SizedBox(height: 4),
              Text('La IA está revisando tu historial', style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      if (_error!.contains('API_KEY_MISSING')) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.key, size: 48, color: Colors.orange),
              const SizedBox(height: 12),
              const Text('API Key no configurada', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Configura tu API Key de Gemini en Ajustes → Educación Financiera IA', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            const Text('Error al generar sugerencias', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: _loadSuggestion,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_suggestion == null || _suggestion!.budgets.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('No se pudieron generar sugerencias. Intenta de nuevo.'),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Presupuestos sugeridos', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ..._suggestion!.budgets.map((b) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.purple.withValues(alpha: 0.15),
                    child: const Icon(Icons.pie_chart, size: 14, color: Colors.purple),
                  ),
                  title: Text(b.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: Text('${b.category} · ${b.period}', style: const TextStyle(fontSize: 11)),
                  trailing: Text('\$${b.budgetedAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              )),
          if (_suggestion!.advice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, size: 18, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_suggestion!.advice, style: const TextStyle(fontSize: 12, height: 1.4)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Puedes editar cada presupuesto manualmente después de guardarlo.',
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAllBudgets() async {
    if (_suggestion == null) return;

    final ds = BudgetDatasource();
    for (final b in _suggestion!.budgets) {
      final model = BudgetModel(
        name: b.name,
        category: b.category,
        budgetedAmount: b.budgetedAmount,
        period: b.period,
        startDate: DateTime.now(),
      );
      await ds.insert(model);
    }

    ref.invalidate(budgetListProvider);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_suggestion!.budgets.length} presupuestos guardados'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}