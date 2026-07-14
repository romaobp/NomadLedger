import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/transaction_model.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';

/// Input para el asistente IA de presupuestos.
class BudgetAiInput {
  final double monthlyIncome;
  final Map<String, double> lastMonthExpenses;
  final List<TransactionModel> recentTransactions;

  BudgetAiInput({
    required this.monthlyIncome,
    required this.lastMonthExpenses,
    required this.recentTransactions,
  });
}

/// Resultado de la sugerencia IA para presupuestos.
class BudgetAiSuggestion {
  final List<AiBudgetItem> budgets;
  final String advice;

  BudgetAiSuggestion({required this.budgets, required this.advice});

  factory BudgetAiSuggestion.fromJson(Map<String, dynamic> json) {
    final budgetsList = (json['budgets'] as List<dynamic>?)
            ?.map((b) => AiBudgetItem.fromJson(b as Map<String, dynamic>))
            .toList() ??
        [];
    return BudgetAiSuggestion(
      budgets: budgetsList,
      advice: json['advice'] as String? ?? '',
    );
  }
}

class AiBudgetItem {
  final String name;
  final String category;
  final double budgetedAmount;
  final String period;

  AiBudgetItem({
    required this.name,
    required this.category,
    required this.budgetedAmount,
    this.period = 'mensual',
  });

  factory AiBudgetItem.fromJson(Map<String, dynamic> json) => AiBudgetItem(
        name: json['name'] as String? ?? '',
        category: json['category'] as String? ?? '',
        budgetedAmount: (json['budgetedAmount'] as num?)?.toDouble() ?? 0,
        period: json['period'] as String? ?? 'mensual',
      );
}

/// Provider que usa la IA para sugerir presupuestos basados en el historial.
final budgetAiProvider = FutureProvider.family<BudgetAiSuggestion, BudgetAiInput>(
    (ref, input) async {
  final gemini = ref.read(geminiServiceProvider);
  final apiKey = await gemini.getApiKey();
  if (apiKey == null || apiKey.isEmpty) {
    throw Exception('API_KEY_MISSING');
  }

  final expensesSummary = input.lastMonthExpenses.entries
      .map((e) => '- ${e.key}: \$${e.value.toStringAsFixed(2)}')
      .join('\n');

  final prompt = '''
Eres un asistente financiero experto. Analiza esta información del usuario:

INGRESOS MENSUALES: \$${input.monthlyIncome.toStringAsFixed(2)}

GASTOS DEL ÚLTIMO MES:
$expensesSummary

HISTORIAL RECIENTE: ${input.recentTransactions.length} transacciones en total

Responde EXACTAMENTE con este JSON (sin markdown, sin código adicional, solo JSON):
{
  "budgets": [
    {"name": "string descriptivo", "category": "string", "budgetedAmount": number, "period": "mensual"}
  ],
  "advice": "string con 2-3 recomendaciones personalizadas basadas en los datos"
}

Genera entre 4 y 8 categorías de presupuesto basadas en el historial real del usuario.
Sé realista con los montos. Si el usuario gasta mucho en una categoría, sugiere un presupuesto acorde.
''';

  const systemPrompt = '''
Eres un experto en finanzas personales y presupuestos.
Responde siempre en español.
Solo devuelve JSON válido, sin texto adicional.
''';

  final response = await gemini.query(apiKey, systemPrompt, prompt);

  // Intentar parsear el JSON de la respuesta
  try {
    // Limpiar la respuesta de posibles marcadores markdown
    var cleanJson = response.trim();
    if (cleanJson.startsWith('```json')) {
      cleanJson = cleanJson.substring(7);
    }
    if (cleanJson.startsWith('```')) {
      cleanJson = cleanJson.substring(3);
    }
    if (cleanJson.endsWith('```')) {
      cleanJson = cleanJson.substring(0, cleanJson.length - 3);
    }
    cleanJson = cleanJson.trim();

    final json = jsonDecode(cleanJson) as Map<String, dynamic>;
    return BudgetAiSuggestion.fromJson(json);
  } catch (e) {
    // Si falla el parseo, devolver un resultado vacío
    return BudgetAiSuggestion(budgets: [], advice: 'No se pudieron generar sugerencias. Intenta de nuevo.');
  }
});