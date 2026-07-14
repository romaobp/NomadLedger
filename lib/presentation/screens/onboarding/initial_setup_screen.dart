import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:nomadledger/core/services/ai_provider_config.dart';
import 'package:nomadledger/core/services/backup_service.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';
import 'package:nomadledger/presentation/providers/settings_provider.dart';

class InitialSetupScreen extends ConsumerStatefulWidget {
  const InitialSetupScreen({super.key});

  @override
  ConsumerState<InitialSetupScreen> createState() => _InitialSetupScreenState();
}

class _InitialSetupScreenState extends ConsumerState<InitialSetupScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 3;

  // Step 1: Currency selection
  String _selectedCurrency = 'USD';
  final List<Map<String, String>> _popularCurrencies = [
    {'code': 'USD', 'name': 'Dólar Estadounidense', 'symbol': '\$'},
    {'code': 'EUR', 'name': 'Euro', 'symbol': '€'},
    {'code': 'ARS', 'name': 'Peso Argentino', 'symbol': '\$'},
    {'code': 'COP', 'name': 'Peso Colombiano', 'symbol': '\$'},
    {'code': 'MXN', 'name': 'Peso Mexicano', 'symbol': '\$'},
    {'code': 'BRL', 'name': 'Real Brasileño', 'symbol': 'R\$'},
    {'code': 'GBP', 'name': 'Libra Esterlina', 'symbol': '£'},
    {'code': 'CLP', 'name': 'Peso Chileno', 'symbol': '\$'},
    {'code': 'PEN', 'name': 'Sol Peruano', 'symbol': 'S/'},
    {'code': 'JPY', 'name': 'Yen Japonés', 'symbol': '¥'},
  ];

  // Step 2: Backup
  final BackupService _backupService = BackupService();
  bool _backupLoading = false;
  GoogleSignInAccount? _googleAccount;

  // Step 3: AI
  AiProviderConfig _selectedProvider = AiProviders.gemini;
  final TextEditingController _apiKeyController = TextEditingController();
  bool _testingConnection = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _checkGoogleStatus();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _checkGoogleStatus() async {
    final signedIn = await _backupService.isSignedIn;
    if (signedIn) {
      final user = await _backupService.currentUser;
      if (mounted) {
        setState(() => _googleAccount = user);
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _backupLoading = true);
    try {
      final account = await _backupService.signIn();
      setState(() {
        _googleAccount = account;
        _backupLoading = false;
      });
    } catch (_) {
      setState(() => _backupLoading = false);
    }
  }

  Future<void> _testAiConnection() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      setState(() {
        _testResult = '⚠️ Por favor, ingresa una clave antes de probar.';
        _testSuccess = false;
      });
      return;
    }

    setState(() {
      _testingConnection = true;
      _testResult = null;
    });

    try {
      final model = _selectedProvider.models.first;
      http.Response response;

      if (_selectedProvider.usesGeminiFormat) {
        final url = 'https://generativelanguage.googleapis.com/v1beta/models/${model.modelId}:generateContent?key=$key';
        response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [{'role': 'user', 'parts': [{'text': 'Di hola en una palabra'}]}],
          }),
        ).timeout(const Duration(seconds: 15));
      } else if (_selectedProvider.id == AiProviderId.cohere) {
        response = await http.post(
          Uri.parse('https://api.cohere.com/v2/chat'),
          headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $key'},
          body: jsonEncode({'model': model.modelId, 'messages': [{'role': 'user', 'content': 'Di hola en una palabra'}]}),
        ).timeout(const Duration(seconds: 15));
      } else {
        final headers = {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $key',
          if (_selectedProvider.id == AiProviderId.openRouter) ...{
            'HTTP-Referer': 'https://nomadledger.app',
            'X-Title': 'NomadLedger',
          },
        };
        response = await http.post(
          Uri.parse(_selectedProvider.baseUrl),
          headers: headers,
          body: jsonEncode({
            'model': model.modelId,
            'messages': [{'role': 'user', 'content': 'Di hola'}],
            'max_tokens': 10,
          }),
        ).timeout(const Duration(seconds: 15));
      }

      final isOk = response.statusCode == 200;
      setState(() {
        _testSuccess = isOk;
        _testResult = isOk
            ? '✅ ¡Conectado correctamente con ${_selectedProvider.displayName}!'
            : '❌ Error (${response.statusCode}): Verifica tu API key.';
        _testingConnection = false;
      });
    } catch (e) {
      setState(() {
        _testSuccess = false;
        _testResult = '❌ Error de red al probar conexión.';
        _testingConnection = false;
      });
    }
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishSetup();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finishSetup() async {
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final geminiService = ref.read(geminiServiceProvider);

    // Save currency
    await settingsNotifier.setDefaultCurrency(_selectedCurrency);

    // Save AI key if provided
    final key = _apiKeyController.text.trim();
    if (key.isNotEmpty) {
      await geminiService.saveSelectedProvider(_selectedProvider.id);
      await geminiService.saveApiKey(key, provider: _selectedProvider.id);
    }

    // Complete onboarding
    await settingsNotifier.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top indicator and progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'NomadLedger',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(
                        'Paso ${_currentStep + 1} de $_totalSteps',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: (_currentStep + 1) / _totalSteps,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            ),

            // Content Area
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) {
                  setState(() => _currentStep = page);
                },
                children: [
                  _buildCurrencyStep(theme),
                  _buildBackupStep(theme),
                  _buildAiStep(theme),
                ],
              ),
            ),

            // Bottom Navigation Buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_currentStep > 0)
                    OutlinedButton(
                      onPressed: _previousStep,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Atrás'),
                    )
                  else
                    const SizedBox.shrink(),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FilledButton(
                      onPressed: _nextStep,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _currentStep == _totalSteps - 1
                            ? 'Comenzar a usar'
                            : 'Siguiente',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 1: Currency Selection ─────────────────────────────────────────────
  Widget _buildCurrencyStep(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'Elige tu Moneda Base',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Esta será la moneda principal de tus informes, presupuestos y patrimonio neto consolidado.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.6,
            ),
            itemCount: _popularCurrencies.length,
            itemBuilder: (context, index) {
              final currency = _popularCurrencies[index];
              final code = currency['code']!;
              final isSelected = _selectedCurrency == code;

              return InkWell(
                onTap: () => setState(() => _selectedCurrency = code),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.primary.withValues(alpha: 0.1)
                        : theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline.withValues(alpha: 0.2),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            code,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? theme.colorScheme.primary : null,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isSelected ? theme.colorScheme.primary : Colors.grey[400],
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              currency['symbol']!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        currency['name']!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Step 2: Backup Setup ───────────────────────────────────────────────────
  Widget _buildBackupStep(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'Respaldo Seguro',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Como viajero, tu teléfono es vital. Configura copias de seguridad automáticas en tu Google Drive personal para nunca perder tus finanzas.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: Icon(
              Icons.cloud_sync,
              size: 100,
              color: theme.colorScheme.primary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 32),
          if (_googleAccount == null) ...[
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: _backupLoading ? null : _signInWithGoogle,
                icon: const Icon(Icons.login),
                label: Text(_backupLoading ? 'Conectando...' : 'Conectar con Google Drive'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Nota: Solo guardamos una copia de tu base de datos en un directorio privado de tu propio Drive.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Google Drive Conectado',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _googleAccount!.email,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: TextButton.icon(
                onPressed: () async {
                  await _backupService.signOut();
                  setState(() => _googleAccount = null);
                },
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Desconectar cuenta',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Step 3: AI Configuration ───────────────────────────────────────────────
  Widget _buildAiStep(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'FinBot Asesor IA',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Activa a FinBot para sugerencias de ahorro, comparativa del costo de vida en tus destinos e inteligencia de viaje integrada.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),

          // Provider selector
          DropdownButtonFormField<AiProviderId>(
            initialValue: _selectedProvider.id,
            decoration: const InputDecoration(
              labelText: 'Proveedor de IA',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            items: AiProviders.all.map((p) {
              return DropdownMenuItem<AiProviderId>(
                value: p.id,
                child: Row(
                  children: [
                    Text(p.icon, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text(p.displayName),
                  ],
                ),
              );
            }).toList(),
            onChanged: (id) {
              if (id != null) {
                setState(() {
                  _selectedProvider = AiProviders.byId(id);
                  _testResult = null;
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // API Key Input
          TextField(
            controller: _apiKeyController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: _selectedProvider.apiKeyLabel,
              hintText: 'Pega tu clave aquí',
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            onChanged: (_) => setState(() => _testResult = null),
          ),
          const SizedBox(height: 8),

          // Tip on how to get API key
          Row(
            children: [
              const Icon(Icons.open_in_new, size: 14, color: Colors.blue),
              const SizedBox(width: 4),
              Text(
                'Obtén tu clave gratis en: ',
                style: theme.textTheme.bodySmall,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    // Just a visual help
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Copiado: ${_selectedProvider.apiKeyUrl}')),
                    );
                  },
                  child: Text(
                    _selectedProvider.apiKeyUrl,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Test Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _testingConnection ? null : _testAiConnection,
              icon: _testingConnection
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.wifi_tethering),
              label: const Text('Probar conexión'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          if (_testResult != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _testSuccess
                    ? Colors.green.withValues(alpha: 0.1)
                    : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _testSuccess ? Colors.green : Colors.red,
                ),
              ),
              child: Text(
                _testResult!,
                style: TextStyle(
                  fontSize: 12,
                  color: _testSuccess ? Colors.green[800] : Colors.red[800],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Puedes dejar este campo en blanco y configurarlo luego desde los ajustes.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
