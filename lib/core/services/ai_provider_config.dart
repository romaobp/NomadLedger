/// Defines all supported AI providers and their models.
enum AiProviderId {
  gemini,
  xai,
  groq,
  openRouter,
  cohere,
  mistral,
}

class AiModel {
  final String id;
  final String displayName;
  final String modelId;
  final AiProviderId provider;
  final bool isFree;
  final String? note;

  const AiModel({
    required this.id,
    required this.displayName,
    required this.modelId,
    required this.provider,
    this.isFree = false,
    this.note,
  });
}

class AiProviderConfig {
  final AiProviderId id;
  final String displayName;
  final String baseUrl;
  final String apiKeyUrl;
  final String apiKeyLabel;
  final bool usesOpenAiFormat;
  final bool usesGeminiFormat;
  final bool usesXaiFormat; // xAI uses /v1/responses endpoint with "input" field
  final List<AiModel> models;
  final String icon;

  const AiProviderConfig({
    required this.id,
    required this.displayName,
    required this.baseUrl,
    required this.apiKeyUrl,
    required this.apiKeyLabel,
    this.usesOpenAiFormat = false,
    this.usesGeminiFormat = false,
    this.usesXaiFormat = false,
    required this.models,
    required this.icon,
  });
}

class AiProviders {
  AiProviders._();

  // ── Google Gemini ──────────────────────────────────────────────────────────
  static const gemini = AiProviderConfig(
    id: AiProviderId.gemini,
    displayName: 'Google Gemini',
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta/models',
    apiKeyUrl: 'https://aistudio.google.com/apikey',
    apiKeyLabel: 'Gemini API Key',
    usesGeminiFormat: true,
    icon: '✦',
    models: [
      AiModel(
        id: 'gemini-1.5-flash',
        displayName: 'Gemini 1.5 Flash',
        modelId: 'gemini-1.5-flash',
        provider: AiProviderId.gemini,
        isFree: true,
        note: 'Gratis · Rápido · Recomendado para empezar',
      ),
      AiModel(
        id: 'gemini-2.0-flash-lite',
        displayName: 'Gemini 2.0 Flash Lite',
        modelId: 'gemini-2.0-flash-lite',
        provider: AiProviderId.gemini,
        isFree: true,
        note: 'Gratis · Más rápido · Versión lite',
      ),
      AiModel(
        id: 'gemini-1.5-pro',
        displayName: 'Gemini 1.5 Pro',
        modelId: 'gemini-1.5-pro',
        provider: AiProviderId.gemini,
        isFree: false,
        note: 'Pago · Más potente',
      ),
    ],
  );

  // ── xAI (Grok) ─────────────────────────────────────────────────────────────
  // Key format: xai-xxxxxxx  |  Register: console.x.ai
  static const xai = AiProviderConfig(
    id: AiProviderId.xai,
    displayName: 'xAI — Grok',
    baseUrl: 'https://api.x.ai/v1/chat/completions',
    apiKeyUrl: 'https://console.x.ai',
    apiKeyLabel: 'xAI API Key (xai-...)',
    usesOpenAiFormat: true, // xAI supports OpenAI-compatible /v1/chat/completions
    icon: '𝕏',
    models: [
      AiModel(
        id: 'grok-3-mini',
        displayName: 'Grok 3 Mini',
        modelId: 'grok-3-mini',
        provider: AiProviderId.xai,
        isFree: true,
        note: 'Gratis con créditos iniciales · Muy inteligente',
      ),
      AiModel(
        id: 'grok-3-mini-fast',
        displayName: 'Grok 3 Mini Fast',
        modelId: 'grok-3-mini-fast',
        provider: AiProviderId.xai,
        isFree: true,
        note: 'Gratis con créditos iniciales · Más rápido',
      ),
      AiModel(
        id: 'grok-2-1212',
        displayName: 'Grok 2',
        modelId: 'grok-2-1212',
        provider: AiProviderId.xai,
        isFree: false,
        note: 'Pago · Alta capacidad de razonamiento',
      ),
    ],
  );

  // ── Groq ───────────────────────────────────────────────────────────────────
  // Key format: gsk_xxxxxxx  |  Register: console.groq.com
  static const groq = AiProviderConfig(
    id: AiProviderId.groq,
    displayName: 'Groq (Llama / Gemma)',
    baseUrl: 'https://api.groq.com/openai/v1/chat/completions',
    apiKeyUrl: 'https://console.groq.com/keys',
    apiKeyLabel: 'Groq API Key (gsk_...)',
    usesOpenAiFormat: true,
    icon: '⚡',
    models: [
      AiModel(
        id: 'llama-3.1-8b-instant',
        displayName: 'Llama 3.1 8B Instant',
        modelId: 'llama-3.1-8b-instant',
        provider: AiProviderId.groq,
        isFree: true,
        note: 'Gratis · 14,400 req/día · Muy rápido',
      ),
      AiModel(
        id: 'gemma2-9b-it',
        displayName: 'Gemma 2 9B',
        modelId: 'gemma2-9b-it',
        provider: AiProviderId.groq,
        isFree: true,
        note: 'Gratis · Excelente en español',
      ),
      AiModel(
        id: 'llama-3.3-70b-versatile',
        displayName: 'Llama 3.3 70B',
        modelId: 'llama-3.3-70b-versatile',
        provider: AiProviderId.groq,
        isFree: true,
        note: 'Gratis · 1,000 req/día · El más inteligente',
      ),
    ],
  );

  // ── OpenRouter ─────────────────────────────────────────────────────────────
  // Key format: sk-or-v1-xxxxxxx  |  Register: openrouter.ai
  static const openRouter = AiProviderConfig(
    id: AiProviderId.openRouter,
    displayName: 'OpenRouter',
    baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
    apiKeyUrl: 'https://openrouter.ai/settings/keys',
    apiKeyLabel: 'OpenRouter API Key (sk-or-...)',
    usesOpenAiFormat: true,
    icon: '🔀',
    models: [
      AiModel(
        id: 'llama-3.1-8b-free',
        displayName: 'Llama 3.1 8B — Gratis',
        modelId: 'meta-llama/llama-3.1-8b-instruct:free',
        provider: AiProviderId.openRouter,
        isFree: true,
        note: 'Totalmente gratis · Sin límite diario',
      ),
      AiModel(
        id: 'llama-3.2-3b-free',
        displayName: 'Llama 3.2 3B — Gratis',
        modelId: 'meta-llama/llama-3.2-3b-instruct:free',
        provider: AiProviderId.openRouter,
        isFree: true,
        note: 'Gratis · Ultra rápido · Liviano',
      ),
      AiModel(
        id: 'mistral-7b-free',
        displayName: 'Mistral 7B — Gratis',
        modelId: 'mistralai/mistral-7b-instruct:free',
        provider: AiProviderId.openRouter,
        isFree: true,
        note: 'Gratis · Excelente en español',
      ),
      AiModel(
        id: 'qwen-7b-free',
        displayName: 'Qwen 2.5 7B — Gratis',
        modelId: 'qwen/qwen-2.5-7b-instruct:free',
        provider: AiProviderId.openRouter,
        isFree: true,
        note: 'Gratis · Muy bueno en razonamiento',
      ),
      AiModel(
        id: 'claude-3-haiku-or',
        displayName: 'Claude 3 Haiku',
        modelId: 'anthropic/claude-3-haiku',
        provider: AiProviderId.openRouter,
        isFree: false,
        note: 'Pago · Muy rápido y preciso',
      ),
      AiModel(
        id: 'gpt-4o-mini-or',
        displayName: 'GPT-4o Mini',
        modelId: 'openai/gpt-4o-mini',
        provider: AiProviderId.openRouter,
        isFree: false,
        note: 'Pago · OpenAI · Muy equilibrado',
      ),
    ],
  );

  // ── Mistral AI ─────────────────────────────────────────────────────────────
  static const mistral = AiProviderConfig(
    id: AiProviderId.mistral,
    displayName: 'Mistral AI',
    baseUrl: 'https://api.mistral.ai/v1/chat/completions',
    apiKeyUrl: 'https://console.mistral.ai/api-keys',
    apiKeyLabel: 'Mistral API Key',
    usesOpenAiFormat: true,
    icon: '🌪',
    models: [
      AiModel(
        id: 'mistral-small',
        displayName: 'Mistral Small 3.1',
        modelId: 'mistral-small-latest',
        provider: AiProviderId.mistral,
        isFree: false,
        note: 'Excelente en español · Muy económico',
      ),
      AiModel(
        id: 'mistral-nemo',
        displayName: 'Mistral Nemo',
        modelId: 'open-mistral-nemo',
        provider: AiProviderId.mistral,
        isFree: false,
        note: 'Rápido · Multilingüe',
      ),
    ],
  );

  // ── Cohere ─────────────────────────────────────────────────────────────────
  static const cohere = AiProviderConfig(
    id: AiProviderId.cohere,
    displayName: 'Cohere',
    baseUrl: 'https://api.cohere.com/v2/chat',
    apiKeyUrl: 'https://dashboard.cohere.com/api-keys',
    apiKeyLabel: 'Cohere API Key',
    usesOpenAiFormat: false,
    icon: '🧠',
    models: [
      AiModel(
        id: 'command-r',
        displayName: 'Command R',
        modelId: 'command-r',
        provider: AiProviderId.cohere,
        isFree: true,
        note: 'Gratis · 1,000 req/mes · Registro sin tarjeta',
      ),
      AiModel(
        id: 'command-r-plus',
        displayName: 'Command R+',
        modelId: 'command-r-plus',
        provider: AiProviderId.cohere,
        isFree: false,
        note: 'Pago · Más potente',
      ),
    ],
  );

  static const all = [gemini, xai, groq, openRouter, mistral, cohere];

  static AiProviderConfig byId(AiProviderId id) =>
      all.firstWhere((p) => p.id == id);

  static AiModel? findModel(String modelId) {
    for (final provider in all) {
      for (final model in provider.models) {
        if (model.id == modelId) return model;
      }
    }
    return null;
  }
}
