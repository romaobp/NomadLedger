import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:nomadledger/core/services/ai_provider_config.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';

// ── Providers ──────────────────────────────────────────────────────────────

final selectedProviderProvider = FutureProvider<AiProviderConfig>((ref) async {
  return ref.read(geminiServiceProvider).getSelectedProvider();
});

final selectedModelProvider = FutureProvider<AiModel>((ref) async {
  return ref.read(geminiServiceProvider).getSelectedModel();
});

// ── Screen ─────────────────────────────────────────────────────────────────

class AiSettingsScreen extends ConsumerStatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  ConsumerState<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends ConsumerState<AiSettingsScreen> {
  AiProviderConfig? _selectedProvider;
  AiModel? _selectedModel;
  // Map of provider id -> api key (loaded from service)
  final Map<AiProviderId, String> _keys = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final svc = ref.read(geminiServiceProvider);
    final provider = await svc.getSelectedProvider();
    final model = await svc.getSelectedModel();

    // Load all keys
    for (final p in AiProviders.all) {
      final k = await svc.getApiKey(provider: p.id);
      if (k != null && k.isNotEmpty) _keys[p.id] = k;
    }

    if (mounted) {
      setState(() {
        _selectedProvider = provider;
        _selectedModel = model;
        _loading = false;
      });
    }
  }

  Future<void> _selectProvider(AiProviderConfig provider) async {
    final svc = ref.read(geminiServiceProvider);
    await svc.saveSelectedProvider(provider.id);
    final model = await svc.getSelectedModel();
    setState(() {
      _selectedProvider = provider;
      _selectedModel = model;
    });
    ref.invalidate(apiKeyProvider);
    ref.invalidate(selectedProviderProvider);
    ref.invalidate(selectedModelProvider);
  }

  Future<void> _selectModel(AiModel model) async {
    final svc = ref.read(geminiServiceProvider);
    await svc.saveSelectedModel(model.id);
    setState(() => _selectedModel = model);
    ref.invalidate(selectedModelProvider);
  }

  Future<void> _saveKey(AiProviderId providerId, String key) async {
    final svc = ref.read(geminiServiceProvider);
    await svc.saveApiKey(key, provider: providerId);
    setState(() => _keys[providerId] = key);
    ref.invalidate(apiKeyProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(title: const Text('IA & Modelos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Current selection banner
          if (_selectedProvider != null && _selectedModel != null)
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Text(_selectedProvider!.icon, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Modelo activo', style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                      Text(_selectedModel!.displayName,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimaryContainer)),
                      Text(_selectedProvider!.displayName,
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                    ],
                  )),
                  if (_selectedModel!.isFree)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(8)),
                      child: const Text('GRATIS', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                ]),
              ),
            ),
          const SizedBox(height: 16),

          // Provider + model list
          ...AiProviders.all.map((provider) => _ProviderSection(
            provider: provider,
            isSelected: _selectedProvider?.id == provider.id,
            selectedModelId: _selectedModel?.id,
            savedKey: _keys[provider.id],
            onProviderTap: () => _selectProvider(provider),
            onModelTap: (model) async {
              await _selectProvider(provider);
              await _selectModel(model);
            },
            onSaveKey: (key) => _saveKey(provider.id, key),
          )),
        ],
      ),
    );
  }
}

// ── Provider section card ─────────────────────────────────────────────────

class _ProviderSection extends StatefulWidget {
  final AiProviderConfig provider;
  final bool isSelected;
  final String? selectedModelId;
  final String? savedKey;
  final VoidCallback onProviderTap;
  final ValueChanged<AiModel> onModelTap;
  final ValueChanged<String> onSaveKey;

  const _ProviderSection({
    required this.provider,
    required this.isSelected,
    required this.selectedModelId,
    required this.savedKey,
    required this.onProviderTap,
    required this.onModelTap,
    required this.onSaveKey,
  });

  @override
  State<_ProviderSection> createState() => _ProviderSectionState();
}

class _ProviderSectionState extends State<_ProviderSection> {
  bool _expanded = false;
  bool _showKey = false;
  late final TextEditingController _keyCtrl;

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController(text: widget.savedKey ?? '');
    _expanded = widget.isSelected;
  }

  @override
  void didUpdateWidget(_ProviderSection old) {
    super.didUpdateWidget(old);
    if (widget.isSelected && !old.isSelected) setState(() => _expanded = true);
  }

  @override
  void dispose() { _keyCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasKey = widget.savedKey != null && widget.savedKey!.isNotEmpty;
    final hasFreeModel = widget.provider.models.any((m) => m.isFree);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: widget.isSelected
            ? BorderSide(color: theme.colorScheme.primary, width: 2)
            : BorderSide.none,
      ),
      child: Column(children: [
        // Header
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Text(widget.provider.icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(widget.provider.displayName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(width: 8),
                    if (hasFreeModel)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                        child: const Text('Modelos gratis', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.w600)),
                      ),
                  ]),
                  Row(children: [
                    Icon(
                      hasKey ? Icons.check_circle : Icons.key_off,
                      size: 14,
                      color: hasKey ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      hasKey ? 'Key configurada' : 'Sin API key',
                      style: TextStyle(fontSize: 12, color: hasKey ? Colors.green : Colors.orange),
                    ),
                  ]),
                ],
              )),
              if (widget.isSelected)
                Icon(Icons.radio_button_checked, color: theme.colorScheme.primary)
              else
                const Icon(Icons.radio_button_unchecked, color: Colors.grey),
              const SizedBox(width: 8),
              Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            ]),
          ),
        ),

        // Expanded content
        if (_expanded) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // API Key input
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _keyCtrl,
                      obscureText: !_showKey,
                      decoration: InputDecoration(
                        labelText: widget.provider.apiKeyLabel,
                        isDense: true,
                        hintText: 'Pega tu API key aquí',
                        suffixIcon: IconButton(
                          icon: Icon(_showKey ? Icons.visibility_off : Icons.visibility, size: 18),
                          onPressed: () => setState(() => _showKey = !_showKey),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: () {
                      final key = _keyCtrl.text.trim();
                      if (key.isNotEmpty) {
                        widget.onSaveKey(key);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Key de ${widget.provider.displayName} guardada')),
                        );
                      }
                    },
                    child: const Text('Guardar'),
                  ),
                ]),
                const SizedBox(height: 6),
                // Link to get key
                Row(children: [
                  const Icon(Icons.open_in_new, size: 13, color: Colors.blue),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: widget.provider.apiKeyUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('URL copiada: ${widget.provider.apiKeyUrl}')),
                      );
                    },
                    child: Text(
                      'Obtener key: ${widget.provider.apiKeyUrl}',
                      style: const TextStyle(fontSize: 11, color: Colors.blue, decoration: TextDecoration.underline),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),

                // Models list
                Text('Modelos disponibles',
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...widget.provider.models.map((model) => _ModelTile(
                  model: model,
                  isSelected: widget.isSelected && widget.selectedModelId == model.id,
                  onTap: () => widget.onModelTap(model),
                )),
                // Test connection button
                const SizedBox(height: 4),
                _TestConnectionButton(
                  provider: widget.provider,
                  savedKey: widget.savedKey,
                  selectedModelId: widget.selectedModelId,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ]),
    );
  }
}

// ── Model tile ────────────────────────────────────────────────────────────

class _ModelTile extends StatelessWidget {
  final AiModel model;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModelTile({required this.model, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.1)
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: theme.colorScheme.primary)
              : null,
        ),
        child: Row(children: [
          Icon(
            isSelected ? Icons.check_circle : Icons.circle_outlined,
            size: 18,
            color: isSelected ? theme.colorScheme.primary : Colors.grey,
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(model.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                if (model.isFree) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(4)),
                    child: const Text('GRATIS', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ],
              ]),
              if (model.note != null)
                Text(model.note!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          )),
        ]),
      ),
    );
  }
}

// ── Test Connection Button ────────────────────────────────────────────────────

class _TestConnectionButton extends StatefulWidget {
  final AiProviderConfig provider;
  final String? savedKey;
  final String? selectedModelId;

  const _TestConnectionButton({
    required this.provider,
    required this.savedKey,
    required this.selectedModelId,
  });

  @override
  State<_TestConnectionButton> createState() => _TestConnectionButtonState();
}

class _TestConnectionButtonState extends State<_TestConnectionButton> {
  bool _testing = false;
  String? _result;
  bool _success = false;

  Future<void> _test() async {
    final key = widget.savedKey ?? '';
    if (key.isEmpty) {
      setState(() {
        _result = '⚠️ Primero guarda tu API key arriba.';
        _success = false;
      });
      return;
    }

    setState(() { _testing = true; _result = null; });

    try {
      final model = widget.provider.models.firstWhere(
        (m) => m.id == widget.selectedModelId,
        orElse: () => widget.provider.models.first,
      );

      http.Response response;

      if (widget.provider.usesGeminiFormat) {
        // Gemini
        final url = 'https://generativelanguage.googleapis.com/v1beta/models/${model.modelId}:generateContent?key=$key';
        response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [{'role': 'user', 'parts': [{'text': 'Di hola en una palabra'}]}],
          }),
        ).timeout(const Duration(seconds: 15));

      } else if (widget.provider.id == AiProviderId.cohere) {
        response = await http.post(
          Uri.parse('https://api.cohere.com/v2/chat'),
          headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $key'},
          body: jsonEncode({'model': model.modelId, 'messages': [{'role': 'user', 'content': 'Di hola en una palabra'}]}),
        ).timeout(const Duration(seconds: 15));

      } else {
        // OpenAI format (xAI, Groq, OpenRouter, Mistral)
        final headers = {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $key',
          if (widget.provider.id == AiProviderId.openRouter) ...{
            'HTTP-Referer': 'https://nomadledger.app',
            'X-Title': 'NomadLedger',
          },
        };
        response = await http.post(
          Uri.parse(widget.provider.baseUrl),
          headers: headers,
          body: jsonEncode({
            'model': model.modelId,
            'messages': [{'role': 'user', 'content': 'Di hola en una palabra'}],
            'max_tokens': 10,
          }),
        ).timeout(const Duration(seconds: 15));
      }

      final statusOk = response.statusCode == 200;
      final body = response.body.length > 300
          ? response.body.substring(0, 300)
          : response.body;

      setState(() {
        _testing = false;
        _success = statusOk;
        _result = statusOk
            ? '✅ Conexión exitosa con ${widget.provider.displayName}\nModelo: ${model.displayName}'
            : '❌ Error ${response.statusCode}:\n$body';
      });

    } catch (e) {
      setState(() {
        _testing = false;
        _success = false;
        _result = '❌ Error de red:\n$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _testing ? null : _test,
          icon: _testing
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.wifi_tethering, size: 16),
          label: Text(_testing ? 'Probando...' : 'Probar conexión'),
        ),
        if (_result != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _success
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _success ? Colors.green : Colors.red,
                width: 1,
              ),
            ),
            child: SelectableText(
              _result!,
              style: TextStyle(
                fontSize: 12,
                color: _success ? Colors.green[800] : Colors.red[800],
                fontFamily: 'monospace',
              ),
            ),
          ),
          if (!_success) ...[
            const SizedBox(height: 6),
            Text(
              _getHint(),
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.orange[700]),
            ),
          ],
        ],
      ],
    );
  }

  String _getHint() {
    final result = _result ?? '';
    if (result.contains('401') || result.contains('invalid_api_key') || result.contains('Unauthorized')) {
      return '💡 La key es incorrecta. Cópiala directo desde el panel del proveedor sin espacios extra.';
    }
    if (result.contains('429') || result.contains('quota') || result.contains('rate_limit')) {
      return '💡 Límite de uso alcanzado. Espera unos minutos o prueba otro modelo.';
    }
    if (result.contains('403')) {
      return '💡 Acceso denegado. Verifica que la key tenga los permisos necesarios.';
    }
    if (result.contains('red') || result.contains('TimeoutException')) {
      return '💡 Error de conexión. Verifica tu internet e intenta de nuevo.';
    }
    if (result.contains('model') && result.contains('not found')) {
      return '💡 Modelo no disponible en tu plan. Prueba otro modelo del mismo proveedor.';
    }
    return '💡 Copia la URL de la key, regístrate y genera una nueva key desde cero.';
  }
}
