import 'package:nomadledger/core/services/gemini_service.dart';

class TravelAdvisorService {
  final GeminiService _gemini = GeminiService();

  Future<String> getTravelTips(String country) async {
    final apiKey = await _gemini.getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API_KEY_MISSING');
    }

    final prompt = '''
Eres un experto en viajes y finanzas internacionales. Proporciona una guía práctica y concisa para viajeros sobre $country.

Incluye SOLO información verificable y práctica en estas categorías:

1. **Moneda y tipo de cambio**: moneda local, si el dólar/euro se acepta, dónde cambiar mejor.
2. **Efectivo vs tarjeta**: ¿es una sociedad de efectivo? ¿aceptan tarjetas de crédito/débito ampliamente? ¿hay contacto sin contacto (NFC)?
3. **Propinas**: costo de vida, cuánto y cuándo dejar propina en restaurantes, taxis, hoteles.
4. **Métodos de pago populares**: apps de pago locales (Mercado Pago, Pix, etc.), billeteras digitales, QR.
5. **ATM y efectivo**: disponibilidad de cajeros, tarifas típicas, límites de retiro.
6. **Nivel de costos**: económico, medio o caro comparado con USA/Europa. Dar ejemplos concretos (ej: comida callejera, menú del día, hostel, hotel mid-range).

Mantén la respuesta en español, amigable y práctica. Máximo 4 párrafos.
''';

    return await _gemini.sendMessage(apiKey, [], prompt, financialContext: null);
  }
}
