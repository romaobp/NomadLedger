import 'package:nomadledger/core/services/gemini_service.dart';

/// All AI-powered country and travel intelligence queries.
class CountryIntelligenceService {
  final GeminiService _gemini;

  CountryIntelligenceService(this._gemini);

  static const _system = '''
Eres un experto en viajes, finanzas internacionales y culturas del mundo.
Responde siempre en español, de forma concisa, práctica y estructurada.
Usa listas cuando sea útil. No inventes datos; si no tienes certeza, indícalo.
Máximo 5 párrafos o 15 ítems de lista por respuesta.
''';

  Future<String> getCashAdvice({
    required String city,
    required String country,
    required String apiKey,
  }) async {
    final prompt = '''
El usuario está viajando a $city, $country.

Responde estas preguntas:
1. ¿Necesita llevar efectivo o puede usar tarjeta de crédito/débito en la mayoría de lugares?
2. ¿Dónde conviene cambiar divisas? (banco, casas de cambio oficiales, aeropuerto, cajeros, etc.)
3. ¿Cuál es la moneda local y cuánto equivale aproximadamente a 1 USD y 1 EUR?
4. ¿Hay límites o comisiones importantes en cajeros?
5. ¿Aceptan Revolut, Wise u otras tarjetas internacionales?
6. Consejos de seguridad con el efectivo en esa ciudad.
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getBestExchangeOptions({
    required String city,
    required String country,
    required String fromCurrency,
    required String toCurrency,
    required String apiKey,
  }) async {
    final prompt = '''
Quiero cambiar $fromCurrency a $toCurrency en $city, $country.

Dame una comparación de opciones para cambiar divisas (tipo "trivago" pero de casas de cambio):
- Bancos locales: pros y contras
- Casas de cambio oficiales: pros y contras
- Cajeros automáticos locales: pros y contras
- Apps como Revolut, Wise, Remitly: pros y contras en este destino
- Aeropuerto vs centro ciudad: diferencia de tasa aproximada
- Cuál opción recomiendas y por qué

Incluye cualquier app local de pago popular en ese país.
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getCostOfLiving({required String countryOrCity, required String apiKey}) async {
    final prompt = '''
Dame información detallada del costo de vida en $countryOrCity:

1. **Nivel general**: ¿Es económico, medio o caro vs. Europa/EEUU?
2. **Comida**: precio típico de comida callejera, menú del día, restaurante mid-range, supermercado (canasta básica).
3. **Alojamiento**: precio por noche en hostel, hotel económico, hotel mid-range, Airbnb.
4. **Transporte**: taxi/uber por km, transporte público por viaje, alquiler de moto o bici.
5. **Entretenimiento**: bar, cine, tour típico.
6. **Servicios**: SIM turista con datos, wifi coworking por día.
7. **Comparación con países vecinos**: ¿es más barato o más caro que sus vecinos?
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getCountryFinancialProfile({
    required String countryOrCity,
    required String apiKey,
  }) async {
    final prompt = '''
Perfil financiero y práctico de $countryOrCity para viajeros:

**MONETARIO**
- Moneda local, cambio aproximado vs USD/EUR
- Propinas: costumbre local, %, cuándo y cuánto
- Métodos de pago aceptados (efectivo, tarjeta, QR, apps locales)
- Apps de pago populares (ej: Mercado Pago, Pix, GoPay, etc.)

**PRECIOS DE REFERENCIA**
- Comida callejera típica
- Restaurante turístico
- Cerveza local
- Café con leche
- Transporte urbano (metro/bus/taxi)
- Entrada a sitio turístico popular

**IMPUESTOS Y FINANZAS**
- IVA o impuesto al consumo: ¿se suma al precio o ya está incluido?
- Tax refund para turistas: ¿existe? ¿cómo funciona?
- Impuesto de salida (aeropuerto)
- ¿Aplica impuesto a servicios digitales/nómadas?

**ÚTIL**
- Horarios comerciales típicos
- Días festivos relevantes (cuando cierran bancos)
- ¿Se puede negociar el precio en mercados?
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getLocalDiscounts({
    required String city,
    required String country,
    required String apiKey,
  }) async {
    final prompt = '''
Dame consejos para ahorrar dinero y encontrar descuentos en $city, $country:

1. **Tarjetas y passes turísticos**: ¿Hay city pass o tarjeta turística que valga la pena?
2. **Días/horarios con descuento**: museos gratis, happy hour, menú del día vs. noche.
3. **Apps útiles**: apps de descuentos, delivery económico, transporte compartido locales.
4. **Mercados locales vs. zonas turísticas**: diferencia de precios.
5. **Temporada**: ¿estamos en temporada alta o baja? ¿Cómo afecta los precios?
6. **Tip de viajero inteligente**: 1 consejo poco conocido para ahorrar en ese destino específico.
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getBasicVocabulary({
    required String country,
    required String apiKey,
  }) async {
    final prompt = '''
Dame el vocabulario financiero y práctico básico para un viajero en $country.

Formato de tabla:
| Español | Idioma local | Pronunciación aproximada |

Incluye estas categorías:
- Saludos básicos (hola, gracias, por favor, disculpe)
- Dinero y pagos (¿cuánto cuesta?, caro, barato, descuento, la cuenta por favor, ¿acepta tarjeta?, efectivo, cambio/vuelto)
- Transporte (taxi, estación, aeropuerto, izquierda, derecha, pare aquí)
- Comida (agua, sin __, soy alérgico, la carta/menú)
- Emergencias (ayuda, hospital, policía, me robaron)

Máximo 30 frases. La pronunciación debe ser intuitiva para un hispanohablante.
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getTaxesForTravelers({
    required String country,
    required String apiKey,
  }) async {
    final prompt = '''
Explícame el tema de impuestos relevante para un viajero o nómada digital que visita $country:

1. **IVA/GST/Tax al consumidor**: ¿está incluido en los precios mostrados o se agrega? ¿Cuánto %?
2. **Tax refund**: ¿puedo recuperar el IVA al salir? ¿Cómo? ¿Monto mínimo?
3. **Impuesto de salida / airport tax**: ¿existe? ¿ya está incluido en el vuelo o se paga aparte?
4. **Para nómadas digitales**: ¿hay visa de nómada digital? ¿debo pagar impuestos si trabajo remotamente más de X días?
5. **Declaración de efectivo**: ¿hay que declarar si traigo más de cierto monto en efectivo?
6. **Doble tributación**: puntos clave si soy residente de otro país.
7. **Consejo práctico**: qué documentos guardar para el regreso.
''';
    return _gemini.query(apiKey, _system, prompt);
  }

  Future<String> getCostOfLivingWorldRanking({required String apiKey}) async {
    const prompt = '''
Dame un mapa/ranking de costo de vida por regiones del mundo para viajeros.

Organízalo así:
**🟢 MUY ECONÓMICO** (ideal para viajeros con presupuesto ajustado)
- Lista de países/regiones con ejemplos de costo diario estimado en USD

**🟡 ECONÓMICO-MODERADO**
- Lista de países/regiones con ejemplos de costo diario estimado en USD

**🟠 MODERADO**
- Lista de países/regiones con ejemplos de costo diario estimado en USD

**🔴 CARO**
- Lista de países/regiones con ejemplos de costo diario estimado en USD

**🔴🔴 MUY CARO**
- Lista de países/regiones con ejemplos de costo diario estimado en USD

Para cada categoría indica qué es típicamente más caro (alojamiento, comida, transporte).
Incluye Latinoamérica con detalle. El costo diario asume viajero mochilero moderado (hostel/hostal, comida local, transporte público).
''';
    return _gemini.query(apiKey, _system, prompt);
  }
}
