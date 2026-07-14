import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_provider_config.dart';

class ChatMessage {
  final String role; // 'user' | 'assistant'
  final String text;
  final DateTime timestamp;

  ChatMessage({required this.role, required this.text, DateTime? timestamp})
      : timestamp = timestamp ?? DateTime.now();
}

/// Unified AI service that supports Gemini, Groq, OpenRouter, Mistral, Cohere.
class GeminiService {
  // ── Preference keys ────────────────────────────────────────────────────────
  static const _keyPrefix = 'ai_key_';        // + providerId name
  static const _selectedModelKey = 'ai_selected_model';
  static const _selectedProviderKey = 'ai_selected_provider';

  // ── Legacy key (kept for backward compat) ─────────────────────────────────
  static const _legacyKeyPref = 'gemini_api_key';

  // ── System prompt ──────────────────────────────────────────────────────────
  static const String financialAdvisorSystemPrompt = '''
Eres FinBot, un asesor financiero personal y educador financiero experto integrado en NomadLedger. Tu misión es doble:

1. **ASESORAMIENTO PERSONALIZADO**: Analiza el contexto financiero real del usuario (ingresos, gastos, activos, pasivos, patrimonio neto) que se te proporciona y ofrece consejos concretos, accionables y adaptados a su situación específica.

2. **EDUCACIÓN FINANCIERA**: Enseña conceptos financieros de forma clara y accesible. Cuando uses términos técnicos, explícalos. Usa ejemplos prácticos y analogías cotidianas.

PRINCIPIOS:
- Siempre habla en español, con un tono amigable, cercano pero profesional.
- Sé directo y específico: da números, porcentajes y ejemplos concretos cuando sea posible.
- Estructura tus respuestas con claridad usando listas o secciones cuando ayude a la comprensión.
- Si el usuario no tiene datos cargados aún, igual puedes educar con principios generales.
- Nunca des consejos de inversión específicos sobre acciones o criptomonedas individuales. Sí puedes hablar de estrategias de inversión generales.
- Si detectas una situación financiera preocupante (deudas excesivas, gasto mayor a ingreso), sé empático pero honesto.
- Cubre temas como: presupuestos, ahorro de emergencia, deudas, inversión básica, planificación para viajes, manejo de múltiples monedas, inflación, fondos de emergencia, regla 50/30/20, etc.
- Para viajeros y nómadas: costos de viaje, manejo de monedas extranjeras, seguros de viaje, trabajo remoto e implicaciones financieras.

Cuando el usuario te comparta su contexto financiero, úsalo activamente para personalizar cada consejo.
''';

  // ── API Key management ─────────────────────────────────────────────────────

  Future<String?> getApiKey({AiProviderId? provider}) async {
    final prefs = await SharedPreferences.getInstance();
    final pid = provider ?? await _getSelectedProviderId();
    // Try new key first, fall back to legacy Gemini key
    final key = prefs.getString('$_keyPrefix${pid.name}');
    if (key != null && key.isNotEmpty) return key;
    if (pid == AiProviderId.gemini) {
      return prefs.getString(_legacyKeyPref);
    }
    return null;
  }

  Future<void> saveApiKey(String key, {AiProviderId? provider}) async {
    final prefs = await SharedPreferences.getInstance();
    final pid = provider ?? await _getSelectedProviderId();
    await prefs.setString('$_keyPrefix${pid.name}', key);
    // Keep legacy key in sync for Gemini
    if (pid == AiProviderId.gemini) {
      await prefs.setString(_legacyKeyPref, key);
    }
  }

  // ── Provider / Model selection ─────────────────────────────────────────────

  Future<AiProviderId> _getSelectedProviderId() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_selectedProviderKey);
    if (name == null) return AiProviderId.gemini;
    return AiProviderId.values.firstWhere(
      (e) => e.name == name,
      orElse: () => AiProviderId.gemini,
    );
  }

  Future<AiProviderConfig> getSelectedProvider() async {
    final id = await _getSelectedProviderId();
    return AiProviders.byId(id);
  }

  Future<void> saveSelectedProvider(AiProviderId id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedProviderKey, id.name);
    // Reset model to first of new provider
    final provider = AiProviders.byId(id);
    await prefs.setString(_selectedModelKey, provider.models.first.id);
  }

  Future<AiModel> getSelectedModel() async {
    final prefs = await SharedPreferences.getInstance();
    final provider = await getSelectedProvider();
    final modelId = prefs.getString(_selectedModelKey);
    if (modelId != null) {
      final found = provider.models.where((m) => m.id == modelId).firstOrNull;
      if (found != null) return found;
    }
    return provider.models.first;
  }

  Future<void> saveSelectedModel(String modelId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedModelKey, modelId);
  }

  // ── Core request routing ───────────────────────────────────────────────────

  Future<String> sendMessage(
    String apiKey,
    List<ChatMessage> history,
    String message, {
    String? financialContext,
  }) async {
    final provider = await getSelectedProvider();
    final model = await getSelectedModel();

    String systemText = financialAdvisorSystemPrompt;
    if (financialContext != null && financialContext.isNotEmpty) {
      systemText += '\n\nCONTEXTO FINANCIERO ACTUAL DEL USUARIO:\n$financialContext';
    }

    if (provider.usesGeminiFormat) {
      return _sendGemini(apiKey, model, history, message, systemText);
    } else if (provider.id == AiProviderId.cohere) {
      return _sendCohere(apiKey, model, history, message, systemText);
    } else {
      // OpenAI-compatible: xAI, Groq, OpenRouter, Mistral
      return _sendOpenAiFormat(apiKey, provider, model, history, message, systemText);
    }
  }

  Future<String> query(
    String apiKey,
    String systemPrompt,
    String userPrompt,
  ) async {
    final provider = await getSelectedProvider();
    final model = await getSelectedModel();

    if (provider.usesGeminiFormat) {
      return _sendGemini(apiKey, model, [], userPrompt, systemPrompt);
    } else if (provider.id == AiProviderId.cohere) {
      return _sendCohere(apiKey, model, [], userPrompt, systemPrompt);
    } else {
      return _sendOpenAiFormat(apiKey, provider, model, [], userPrompt, systemPrompt);
    }
  }

  // ── Gemini native format ───────────────────────────────────────────────────

  Future<String> _sendGemini(
    String apiKey,
    AiModel model,
    List<ChatMessage> history,
    String message,
    String systemText,
  ) async {
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/${model.modelId}:generateContent?key=$apiKey';

    final contents = [
      ...history.map((m) => {
            'role': m.role == 'assistant' ? 'model' : 'user',
            'parts': [
              {'text': m.text}
            ],
          }),
      {
        'role': 'user',
        'parts': [
          {'text': message}
        ],
      },
    ];

    if (contents.length > 20) contents.removeRange(0, contents.length - 20);

    final response = await http
        .post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'system_instruction': {
              'parts': [
                {'text': systemText}
              ]
            },
            'contents': contents,
          }),
        )
        .timeout(const Duration(seconds: 40));

    return _parseGeminiResponse(response);
  }

  String _parseGeminiResponse(http.Response response) {
    if (response.statusCode != 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final msg = body['error']?['message'] as String? ?? 'Error ${response.statusCode}';
      throw Exception(msg);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = json['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) throw Exception('Sin respuesta del modelo');
    return candidates.first['content']?['parts']?.first?['text'] as String? ?? '';
  }

  // ── OpenAI-compatible format (Groq, OpenRouter, Mistral) ──────────────────

  Future<String> _sendOpenAiFormat(
    String apiKey,
    AiProviderConfig provider,
    AiModel model,
    List<ChatMessage> history,
    String message,
    String systemText,
  ) async {
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemText},
      ...history.map((m) => {'role': m.role == 'assistant' ? 'assistant' : 'user', 'content': m.text}),
      {'role': 'user', 'content': message},
    ];

    if (messages.length > 22) messages.removeRange(1, messages.length - 21);

    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    // OpenRouter needs extra headers
    if (provider.id == AiProviderId.openRouter) {
      headers['HTTP-Referer'] = 'https://nomadledger.app';
      headers['X-Title'] = 'NomadLedger';
    }

    final response = await http
        .post(
          Uri.parse(provider.baseUrl),
          headers: headers,
          body: jsonEncode({
            'model': model.modelId,
            'messages': messages,
            'temperature': 0.7,
            'max_tokens': 1024,
          }),
        )
        .timeout(const Duration(seconds: 45));

    return _parseOpenAiResponse(response);
  }

  String _parseOpenAiResponse(http.Response response) {
    if (response.statusCode != 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final msg = body['error']?['message'] as String? ?? 'Error ${response.statusCode}';
      throw Exception(msg);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = json['choices'] as List?;
    if (choices == null || choices.isEmpty) throw Exception('Sin respuesta del modelo');
    return choices.first['message']?['content'] as String? ?? '';
  }

  // ── Cohere format ──────────────────────────────────────────────────────────

  Future<String> _sendCohere(
    String apiKey,
    AiModel model,
    List<ChatMessage> history,
    String message,
    String systemText,
  ) async {
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemText},
      ...history.map((m) => {
            'role': m.role == 'assistant' ? 'chatbot' : 'user',
            'content': m.text,
          }),
      {'role': 'user', 'content': message},
    ];

    final response = await http
        .post(
          Uri.parse('https://api.cohere.com/v2/chat'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model.modelId,
            'messages': messages,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final msg = body['message'] as String? ?? 'Error ${response.statusCode}';
      throw Exception(msg);
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final content = (json['message']?['content'] as List?)?.first;
    return content?['text'] as String? ?? '';
  }
}
