import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/backup_service.dart';
import 'package:nomadledger/core/services/export_service.dart';
import 'package:nomadledger/core/services/notification_service.dart';
import 'package:nomadledger/data/repositories/asset_repository_impl.dart';
import 'package:nomadledger/data/repositories/liability_repository_impl.dart';
import 'package:nomadledger/data/repositories/transaction_repository_impl.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';
import 'package:nomadledger/presentation/providers/settings_provider.dart';
import 'package:nomadledger/presentation/screens/settings/ai_settings_screen.dart';
import 'package:intl/intl.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        children: [
          _SectionHeader(title: 'Apariencia'),
          SwitchListTile(
            title: const Text('Modo oscuro'),
            subtitle: const Text('Alternar entre tema claro y oscuro'),
            value: settings.themeMode == ThemeMode.dark,
            onChanged: (v) => ref.read(settingsProvider.notifier).setThemeMode(v ? ThemeMode.dark : ThemeMode.light),
            secondary: Icon(settings.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
          ),
          const Divider(),
          _SectionHeader(title: 'Moneda'),
          ListTile(
            leading: const Icon(Icons.attach_money),
            title: const Text('Moneda por defecto'),
            subtitle: Text(settings.defaultCurrency),
            onTap: () => _showCurrencyPicker(context, ref, settings.defaultCurrency),
          ),
          const Divider(),
          _SectionHeader(title: 'Datos'),
          ListTile(
            leading: const Icon(Icons.file_download),
            title: const Text('Exportar datos'),
            subtitle: const Text('CSV de movimientos, activos y pasivos'),
            onTap: () => _exportData(context),
          ),
          _BackupTile(),
          const Divider(),
          _SectionHeader(title: 'Notificaciones'),
          _NotificationsTile(),
          const Divider(),
          _SectionHeader(title: 'Educación Financiera IA'),
          _AiModelTile(),
          const Divider(),
          _SectionHeader(title: 'Acerca de'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('NomadLedger'),
            subtitle: Text('Versión 1.0.0 · Gestión financiera inteligente para nómadas'),
          ),
          const SizedBox(height: 32),
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmReset(context),
              icon: const Icon(Icons.delete_forever, color: Colors.red),
              label: const Text('Restablecer todos los datos', style: TextStyle(color: Colors.red)),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showCurrencyPicker(BuildContext context, WidgetRef ref, String current) {
    final currencies = ['USD', 'EUR', 'ARS', 'BRL', 'COP', 'MXN', 'GBP', 'JPY', 'CLP', 'PEN'];
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Moneda por defecto'),
        children: currencies
            .map((c) => SimpleDialogOption(
                  onPressed: () {
                    ref.read(settingsProvider.notifier).setDefaultCurrency(c);
                    Navigator.pop(context);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(current == c ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20),
                        const SizedBox(width: 12),
                        Text(c, style: TextStyle(fontWeight: current == c ? FontWeight.bold : FontWeight.normal)),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Future<void> _exportData(BuildContext context) async {
    final scaffold = ScaffoldMessenger.of(context);
    try {
      final txRepo = TransactionRepositoryImpl();
      final assetRepo = AssetRepositoryImpl();
      final liabilityRepo = LiabilityRepositoryImpl();

      final txs = await txRepo.getAll();
      final assets = await assetRepo.getAll();
      final liabilities = await liabilityRepo.getAll();

      await ExportService().exportAll(transactions: txs, assets: assets, liabilities: liabilities);
      scaffold.showSnackBar(const SnackBar(content: Text('Archivos CSV generados')));
    } catch (e) {
      scaffold.showSnackBar(SnackBar(content: Text('Error al exportar: $e')));
    }
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Restablecer todos los datos?'),
        content: const Text('Esta acción eliminará todos los movimientos, activos y pasivos. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final txRepo = TransactionRepositoryImpl();
              final assetRepo = AssetRepositoryImpl();
              final liabilityRepo = LiabilityRepositoryImpl();
              final txs = await txRepo.getAll();
              for (final t in txs) { if (t.id != null) await txRepo.delete(t.id!); }
              final assets = await assetRepo.getAll();
              for (final a in assets) { if (a.id != null) await assetRepo.delete(a.id!); }
              final liabs = await liabilityRepo.getAll();
              for (final l in liabs) { if (l.id != null) await liabilityRepo.delete(l.id!); }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );
  }
}

// ─── AI Model tile (replaces old ApiKeyTile) ─────────────────────────────────

class _AiModelTile extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final svc = ref.read(geminiServiceProvider);
    return FutureBuilder(
      future: Future.wait([svc.getSelectedProvider(), svc.getSelectedModel()]),
      builder: (context, snap) {
        final provider = snap.data?[0] as dynamic;
        final model = snap.data?[1] as dynamic;
        return ListTile(
          leading: Text(provider?.icon ?? '🤖', style: const TextStyle(fontSize: 22)),
          title: Text(model?.displayName ?? 'Configurar modelo IA'),
          subtitle: Text(provider?.displayName ?? 'Toca para seleccionar'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AiSettingsScreen()),
          ).then((_) => ref.invalidate(apiKeyProvider)),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
    );
  }
}

// ─── Backup tile ──────────────────────────────────────────────────────────────

class _BackupTile extends ConsumerStatefulWidget {
  @override
  ConsumerState<_BackupTile> createState() => _BackupTileState();
}

class _BackupTileState extends ConsumerState<_BackupTile> {
  final _backup = BackupService();
  bool _loading = false;
  String? _lastDate;
  bool? _signedIn;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final si = await _backup.isSignedIn;
    final lastBackup = await _backup.getLastBackupDate();
    if (mounted) {
      setState(() {
        _signedIn = si;
        _lastDate = lastBackup != null ? DateFormat('dd/MM/yy HH:mm').format(lastBackup) : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.cloud_upload),
          title: const Text('Backup en Google Drive'),
          subtitle: Text(_signedIn == true
              ? (_lastDate != null ? 'Último: $_lastDate' : 'Aún sin backup')
              : 'Conecta tu cuenta de Google'),
          trailing: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
          onTap: () async {
            if (_signedIn != true) {
              setState(() => _loading = true);
              final user = await _backup.signIn();
              setState(() { _loading = false; _signedIn = user != null; });
              return;
            }
            setState(() => _loading = true);
            try {
              await _backup.backupToDrive();
              await _load();
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Backup subido a Google Drive')));
            } catch (e) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
            }
            setState(() => _loading = false);
          },
        ),
        ListTile(
          leading: const Icon(Icons.file_download_outlined),
          title: const Text('Backup local (JSON)'),
          subtitle: const Text('Exporta todos los datos como archivo JSON'),
          onTap: () async {
            try {
              final path = await _backup.exportLocalBackup();
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Guardado en: $path')));
            } catch (e) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
            }
          },
        ),
      ],
    );
  }
}

// ─── Notifications tile ───────────────────────────────────────────────────────

class _NotificationsTile extends StatefulWidget {
  @override
  State<_NotificationsTile> createState() => _NotificationsTileState();
}

class _NotificationsTileState extends State<_NotificationsTile> {
  bool _dailyEnabled = false;
  int _hour = 21;
  int _minute = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.schedule),
          title: const Text('Recordatorio diario'),
          subtitle: Text(_dailyEnabled
              ? 'Todos los días a ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}'
              : 'Recibe un recordatorio para registrar gastos'),
          value: _dailyEnabled,
          onChanged: (v) async {
            if (v) {
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: _hour, minute: _minute),
              );
              if (time != null) {
                setState(() { _dailyEnabled = true; _hour = time.hour; _minute = time.minute; });
                await NotificationService().scheduleDailyReminder(hour: _hour, minute: _minute);
              }
            } else {
              setState(() => _dailyEnabled = false);
              await NotificationService().cancelDailyReminder();
            }
          },
        ),
      ],
    );
  }
}
