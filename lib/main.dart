import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/notification_service.dart';
import 'package:nomadledger/core/theme/app_theme.dart';
import 'package:nomadledger/presentation/providers/exchange_alert_provider.dart';
import 'package:nomadledger/presentation/providers/settings_provider.dart';
import 'package:nomadledger/presentation/screens/home_shell.dart';
import 'package:nomadledger/presentation/screens/onboarding/initial_setup_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize notifications
  await NotificationService().initialize();
  await NotificationService().requestPermissions();
  // Check exchange alerts on startup
  checkExchangeAlerts();
  runApp(const ProviderScope(child: NomadLedgerApp()));
}

class NomadLedgerApp extends ConsumerWidget {
  const NomadLedgerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'NomadLedger',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      home: settings.isOnboarded ? const HomeShell() : const InitialSetupScreen(),
    );
  }
}
