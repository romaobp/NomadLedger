import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:intl/intl.dart';
import 'package:nomadledger/data/models/transaction_model.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';
import 'package:nomadledger/presentation/providers/ai_insights_provider.dart';
import 'package:nomadledger/presentation/providers/transaction_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class ReceiptScannerScreen extends ConsumerStatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  ConsumerState<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends ConsumerState<ReceiptScannerScreen> {
  CameraController? _cameraCtrl;
  bool _cameraReady = false;
  bool _scanning = false;
  Map<String, dynamic>? _extracted;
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
      if (cameras.isEmpty) { setState(() => _error = 'No hay cámara'); return; }
      _cameraCtrl = CameraController(cameras.first, ResolutionPreset.high);
      await _cameraCtrl!.initialize();
      if (mounted) setState(() => _cameraReady = true);
    } catch (e) {
      setState(() => _error = 'Error cámara: $e');
    }
  }

  Future<void> _captureAndAnalyze() async {
    if (!_cameraReady || _scanning) return;
    setState(() { _scanning = true; _extracted = null; });

    try {
      final image = await _cameraCtrl!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);
      final recognizer = TextRecognizer();
      final result = await recognizer.processImage(inputImage);
      recognizer.close();
      final text = result.text;
      try { await File(image.path).delete(); } catch (_) {}

      if (text.trim().isEmpty) {
        setState(() { _scanning = false; _error = 'No se detectó texto. Intenta con mejor iluminación.'; });
        return;
      }

      setState(() => _extracted = null);  // clear previous

      // Use AI to extract transaction data
      final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
      if (apiKey.isEmpty) {
        setState(() { _scanning = false; _error = 'Configura tu API Key de Gemini en Ajustes.'; });
        return;
      }

      final svc = ref.read(aiInsightsServiceProvider);
      final jsonStr = await svc.analyzeReceiptText(ocrText: text, apiKey: apiKey);

      // Parse JSON response
      try {
        final clean = jsonStr.replaceAll('```json', '').replaceAll('```', '').trim();
        final parsed = jsonDecode(clean) as Map<String, dynamic>;
        setState(() { _extracted = parsed; _scanning = false; });
      } catch (_) {
        setState(() { _scanning = false; _error = 'No se pudo extraer datos del recibo.'; });
      }
    } catch (e) {
      setState(() { _scanning = false; _error = 'Error: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Escanear Recibo')),
      body: Column(
        children: [
          // Camera preview
          Expanded(
            flex: 3,
            child: _error != null && !_cameraReady
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.camera_alt, size: 64, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                  ]))
                : _cameraReady
                    ? Stack(children: [
                        SizedBox.expand(child: CameraPreview(_cameraCtrl!)),
                        Center(child: Container(
                          width: 300, height: 400,
                          decoration: BoxDecoration(
                            border: Border.all(color: theme.colorScheme.primary, width: 2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        )),
                        if (_scanning)
                          Container(
                            color: Colors.black45,
                            child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              CircularProgressIndicator(color: Colors.white),
                              SizedBox(height: 12),
                              Text('Analizando recibo con IA...', style: TextStyle(color: Colors.white)),
                            ])),
                          ),
                      ])
                    : const Center(child: CircularProgressIndicator()),
          ),
          // Bottom panel
          Container(
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.all(16),
            child: _extracted != null
                ? _ExtractedDataCard(data: _extracted!, ref: ref, onReset: () => setState(() { _extracted = null; _error = null; }))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(_error!, style: const TextStyle(color: Colors.orange, fontSize: 12), textAlign: TextAlign.center),
                        ),
                      const Text('Enfoca el recibo dentro del marco y toca Escanear', style: TextStyle(fontSize: 12), textAlign: TextAlign.center),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: _cameraReady && !_scanning ? _captureAndAnalyze : null,
                        icon: const Icon(Icons.document_scanner),
                        label: Text(_scanning ? 'Analizando...' : 'Escanear y extraer datos'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ─── Extracted data card ──────────────────────────────────────────────────────

class _ExtractedDataCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> data;
  final WidgetRef ref;
  final VoidCallback onReset;
  const _ExtractedDataCard({required this.data, required this.ref, required this.onReset});

  @override
  ConsumerState<_ExtractedDataCard> createState() => _ExtractedDataCardState();
}

class _ExtractedDataCardState extends ConsumerState<_ExtractedDataCard> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _descCtrl;
  late String _category;
  late DateTime _date;
  bool _saved = false;

  static const _categories = [
    'Alimentación', 'Transporte', 'Hospedaje', 'Entretenimiento',
    'Salud', 'Ropa', 'Seguros', 'Suscripciones', 'Trabajo', 'Inversión', 'Otro',
  ];

  @override
  void initState() {
    super.initState();
    final amount = widget.data['monto'] ?? 0.0;
    _amountCtrl = TextEditingController(text: amount.toString());
    _descCtrl = TextEditingController(text: widget.data['establecimiento'] ?? widget.data['descripcion'] ?? '');
    final rawCat = widget.data['categoria'] as String? ?? 'Otro';
    _category = _categories.contains(rawCat) ? rawCat : 'Otro';
    final rawDate = widget.data['fecha'] as String?;
    _date = rawDate != null && rawDate != 'null'
        ? DateTime.tryParse(rawDate) ?? DateTime.now()
        : DateTime.now();
  }

  @override
  void dispose() { _amountCtrl.dispose(); _descCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_saved) {
      return Column(children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 48),
        const SizedBox(height: 8),
        const Text('¡Gasto registrado!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: widget.onReset, child: const Text('Escanear otro'))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Listo'))),
        ]),
      ]);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.auto_awesome, size: 18, color: Colors.green),
            const SizedBox(width: 8),
            const Text('Datos extraídos — verifica y ajusta', style: TextStyle(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Monto (\$)', isDense: true),
            )),
            const SizedBox(width: 10),
            Expanded(child: DropdownButtonFormField<String>(
              initialValue: _category,
              isDense: true,
              decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            )),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(labelText: 'Descripción / Establecimiento', isDense: true),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () async {
              final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2035));
              if (d != null) setState(() => _date = d);
            },
            icon: const Icon(Icons.calendar_today, size: 16),
            label: Text('Fecha: ${DateFormat('dd/MM/yyyy').format(_date)}'),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: widget.onReset, child: const Text('Descartar'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(
              onPressed: () async {
                final amount = double.tryParse(_amountCtrl.text) ?? 0;
                if (amount <= 0) return;
                final tx = TransactionModel(
                  type: 'gasto',
                  category: _category,
                  amount: amount,
                  description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
                  date: _date,
                );
                await TransactionRepositoryImpl().insert(tx);
                widget.ref.invalidate(transactionListProvider);
                widget.ref.invalidate(totalGastosProvider);
                setState(() => _saved = true);
              },
              child: const Text('Guardar gasto'),
            )),
          ]),
        ],
      ),
    );
  }
}
