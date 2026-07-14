import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:nomadledger/core/services/currency_config.dart';
import 'package:nomadledger/presentation/providers/exchange_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class PriceScannerScreen extends ConsumerStatefulWidget {
  const PriceScannerScreen({super.key});

  @override
  ConsumerState<PriceScannerScreen> createState() => _PriceScannerScreenState();
}

class _PriceScannerScreenState extends ConsumerState<PriceScannerScreen> {
  CameraController? _cameraCtrl;
  bool _cameraReady = false;
  bool _scanning = false;
  String? _scannedText;
  double? _detectedAmount;
  String _fromCurrency = 'EUR';
  String _toCurrency = 'USD';
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _cameraCtrl?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() => _error = 'Permiso de cámara denegado');
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'No se encontró cámara');
        return;
      }
      _cameraCtrl = CameraController(cameras.first, ResolutionPreset.high);
      await _cameraCtrl!.initialize();
      if (mounted) setState(() => _cameraReady = true);
    } catch (e) {
      setState(() => _error = 'Error al iniciar cámara: $e');
    }
  }

  Future<void> _captureAndScan() async {
    if (_cameraCtrl == null || !_cameraReady || _scanning) return;
    setState(() { _scanning = true; _scannedText = null; _detectedAmount = null; });

    try {
      final image = await _cameraCtrl!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);
      final recognizer = TextRecognizer();
      final result = await recognizer.processImage(inputImage);
      recognizer.close();

      final fullText = result.text;
      final amount = _extractAmount(fullText);

      setState(() {
        _scannedText = fullText;
        _detectedAmount = amount;
        _scanning = false;
      });

      // Delete temp image
      try { await File(image.path).delete(); } catch (_) {}
    } catch (e) {
      setState(() { _scanning = false; _error = 'Error al escanear: $e'; });
    }
  }

  double? _extractAmount(String text) {
    // Try to find a price pattern: 12.99, 1.234,56, €12, $34.5, etc.
    final patterns = [
      RegExp(r'[\€\$\£\¥]?\s*(\d{1,4}[.,]\d{2})\b'),
      RegExp(r'\b(\d{1,4}[.,]\d{2})\s*[\€\$\£\¥]'),
      RegExp(r'\b(\d+)\s*[\€\$\£\¥]'),
      RegExp(r'[\€\$\£\¥]\s*(\d+)'),
    ];

    for (final p in patterns) {
      final match = p.firstMatch(text);
      if (match != null) {
        final raw = match.group(1)!.replaceAll(',', '.');
        final val = double.tryParse(raw);
        if (val != null && val > 0) return val;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratesAsync = ref.watch(exchangeRatesProvider(_fromCurrency));

    return Scaffold(
      appBar: AppBar(title: const Text('Escáner de Precios')),
      body: Column(
        children: [
          // Camera preview
          Expanded(
            flex: 3,
            child: _error != null
                ? Center(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.camera_alt, size: 64, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                    ],
                  ))
                : _cameraReady
                    ? Stack(
                        children: [
                          SizedBox.expand(child: CameraPreview(_cameraCtrl!)),
                          // Crosshair overlay
                          Center(
                            child: Container(
                              width: 260,
                              height: 160,
                              decoration: BoxDecoration(
                                border: Border.all(color: theme.colorScheme.primary, width: 2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 0, right: 0,
                            child: Center(
                              child: Text(
                                'Apunta al precio y toca el botón',
                                style: const TextStyle(color: Colors.white, fontSize: 13, shadows: [Shadow(blurRadius: 4, color: Colors.black)]),
                              ),
                            ),
                          ),
                        ],
                      )
                    : const Center(child: CircularProgressIndicator()),
          ),
          // Controls
          Container(
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Currency selectors
                Row(
                  children: [
                    const Text('De:', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _fromCurrency,
                        isDense: true,
                        items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text('${CurrencyConfig.symbolOf(c)} $c'))).toList(),
                        onChanged: (v) => setState(() { _fromCurrency = v!; _detectedAmount = null; }),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text('A:', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _toCurrency,
                        isDense: true,
                        items: CurrencyConfig.popular.map((c) => DropdownMenuItem(value: c, child: Text('${CurrencyConfig.symbolOf(c)} $c'))).toList(),
                        onChanged: (v) => setState(() { _toCurrency = v!; _detectedAmount = null; }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Result
                if (_detectedAmount != null)
                  ratesAsync.when(
                    data: (rates) {
                      final converted = rates.convert(_detectedAmount!, _fromCurrency, _toCurrency);
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${CurrencyConfig.symbolOf(_fromCurrency)} ${_detectedAmount!.toStringAsFixed(2)} $_fromCurrency',
                              style: theme.textTheme.titleSmall,
                            ),
                            const Icon(Icons.arrow_downward, size: 16),
                            Text(
                              '${CurrencyConfig.symbolOf(_toCurrency)} ${converted.toStringAsFixed(2)} $_toCurrency',
                              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimaryContainer),
                            ),
                          ],
                        ),
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => const Text('Sin tasas disponibles', style: TextStyle(color: Colors.orange)),
                  )
                else if (_scannedText != null && _detectedAmount == null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                    child: const Text('No se detectó un precio. Intenta apuntar más cerca.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
                  )
                else
                  const Text('Toca "Escanear" para detectar un precio automáticamente.', style: TextStyle(fontSize: 12), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _cameraReady && !_scanning ? _captureAndScan : null,
                    icon: _scanning ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.camera_alt),
                    label: Text(_scanning ? 'Escaneando...' : 'Escanear precio'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
