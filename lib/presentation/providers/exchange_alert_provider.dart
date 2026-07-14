import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/notification_service.dart';
import 'package:nomadledger/data/datasources/local/exchange_alert_datasource.dart';
import 'package:nomadledger/data/models/exchange_alert_model.dart';
import 'package:nomadledger/data/repositories/exchange_repository_impl.dart';

final exchangeAlertDatasourceProvider =
    Provider<ExchangeAlertDatasource>((_) => ExchangeAlertDatasource());

final exchangeAlertListProvider =
    FutureProvider.autoDispose<List<ExchangeAlertModel>>((ref) {
  return ref.read(exchangeAlertDatasourceProvider).getAll();
});

/// Checks all active alerts against current rates and fires notifications.
Future<void> checkExchangeAlerts() async {
  final ds = ExchangeAlertDatasource();
  final alerts = await ds.getActive();
  final repo = ExchangeRepositoryImpl();
  final notif = NotificationService();

  for (final alert in alerts) {
    try {
      final rates = await repo.getRates(alert.fromCurrency);
      final currentRate = rates.rates[alert.toCurrency] ?? 0;

      final triggered = alert.condition == 'above'
          ? currentRate >= alert.targetRate
          : currentRate <= alert.targetRate;

      if (triggered) {
        await notif.showExchangeAlert(
          from: alert.fromCurrency,
          to: alert.toCurrency,
          rate: currentRate,
          condition: alert.condition,
        );
        // Mark as triggered (deactivate to avoid spam)
        await ds.update(ExchangeAlertModel(
          id: alert.id,
          fromCurrency: alert.fromCurrency,
          toCurrency: alert.toCurrency,
          targetRate: alert.targetRate,
          condition: alert.condition,
          isActive: false,
          lastTriggered: DateTime.now(),
          createdAt: alert.createdAt,
        ));
      }
    } catch (_) {
      // Skip if no connectivity
    }
  }
}
