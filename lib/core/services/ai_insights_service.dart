import 'package:nomadledger/core/services/gemini_service.dart';

/// Proactive AI pattern detection & insights.
class AiInsightsService {
  final GeminiService _gemini;

  AiInsightsService(this._gemini);

  static const _system = '''
Eres un analista financiero personal experto. Analiza los datos financieros del usuario y detecta patrones, anomalías y oportunidades de mejora.
Sé directo, específico con números y usa un tono empático pero honesto.
Responde siempre en español. Máximo 300 palabras por insight.
''';

  Future<String> analyzeSpendingPatterns({
    required Map<String, double> gastosPorCategoria,
    required Map<String, double> balanceMensual,
    required double totalIngresos,
    required double totalGastos,
    required String apiKey,
  }) async {
    final buffer = StringBuffer();
    buffer.writeln('DATOS FINANCIEROS DEL USUARIO:');
    buffer.writeln('- Ingresos totales: \$${totalIngresos.toStringAsFixed(2)}');
    buffer.writeln('- Gastos totales: \$${totalGastos.toStringAsFixed(2)}');
    buffer.writeln('- Tasa de ahorro: ${totalIngresos > 0 ? ((1 - totalGastos / totalIngresos) * 100).toStringAsFixed(1) : 0}%');
    buffer.writeln('\nGastos por categoría:');
    for (final e in gastosPorCategoria.entries) {
      final pct = totalGastos > 0 ? (e.value / totalGastos * 100).toStringAsFixed(1) : '0';
      buffer.writeln('  - ${e.key}: \$${e.value.toStringAsFixed(2)} ($pct%)');
    }
    buffer.writeln('\nBalance mensual (últimos 6 meses):');
    for (final e in balanceMensual.entries) {
      buffer.writeln('  - ${e.key}: \$${e.value.toStringAsFixed(2)}');
    }

    const prompt = '''
Analiza estos datos y proporciona:
1. **Patrón principal detectado**: ¿Qué tendencia positiva o negativa ves?
2. **Categoría problemática**: ¿Alguna categoría tiene un gasto desproporcionado?
3. **Oportunidad de ahorro**: Una acción concreta que puede mejorar las finanzas.
4. **Alerta**: Si hay algo urgente (gasto > ingreso, deuda creciente, etc.).

Sé conciso y usa datos reales de los números proporcionados.
''';

    return _gemini.query(apiKey, _system, '${buffer.toString()}\n\n$prompt');
  }

  Future<String> analyzeReceiptText({
    required String ocrText,
    required String apiKey,
  }) async {
    final prompt = '''
Este es el texto extraído de un recibo/factura mediante OCR:

"""
$ocrText
"""

Extrae y devuelve SOLO un JSON con este formato exacto (sin markdown, sin explicaciones):
{
  "monto": 0.00,
  "moneda": "USD",
  "categoria": "Alimentación",
  "descripcion": "descripción breve",
  "fecha": "YYYY-MM-DD o null si no aparece",
  "establecimiento": "nombre del lugar o null"
}

Categorías válidas: Alimentación, Transporte, Hospedaje, Entretenimiento, Salud, Ropa, Seguros, Suscripciones, Trabajo, Inversión, Otro.
Si no puedes determinar el monto con certeza, usa 0.
''';

    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getTripSummary({
    required String tripName,
    required String destination,
    required double budget,
    required double spent,
    required int durationDays,
    required Map<String, double> spentByCategory,
    required String apiKey,
  }) async {
    final buffer = StringBuffer();
    buffer.writeln('RESUMEN DEL VIAJE: $tripName a $destination');
    buffer.writeln('- Duración: $durationDays días');
    buffer.writeln('- Presupuesto: \$${budget.toStringAsFixed(2)}');
    buffer.writeln('- Gastado: \$${spent.toStringAsFixed(2)}');
    buffer.writeln('- Diferencia: \$${(budget - spent).toStringAsFixed(2)}');
    buffer.writeln('- Promedio diario: \$${(durationDays > 0 ? spent / durationDays : 0).toStringAsFixed(2)}');
    if (spentByCategory.isNotEmpty) {
      buffer.writeln('\nGastos por categoría:');
      for (final e in spentByCategory.entries) {
        buffer.writeln('  - ${e.key}: \$${e.value.toStringAsFixed(2)}');
      }
    }

    const prompt = '''
Genera un análisis del viaje con:
1. **Resumen ejecutivo**: ¿Fue un viaje dentro del presupuesto? ¿Cuál fue el costo diario?
2. **Mayor gasto**: Categoría que más pesó y si fue razonable.
3. **Lección para el próximo viaje**: Una recomendación basada en los números.
4. **Comparación**: ¿Este presupuesto diario es bajo/medio/alto para ese destino?
''';

    return _gemini.query(apiKey, _system, '${buffer.toString()}\n\n$prompt');
  }
}
