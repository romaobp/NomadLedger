import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // ── Budget alert ──────────────────────────────────────────────────────────
  Future<void> showBudgetAlert({
    required String categoryName,
    required double percent,
    required double remaining,
  }) async {
    await _plugin.show(
      1000,
      '⚠️ Presupuesto: $categoryName',
      '${percent.toStringAsFixed(0)}% usado — te quedan \$${remaining.toStringAsFixed(2)}',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_alerts',
          'Alertas de Presupuesto',
          channelDescription: 'Notificaciones cuando tu presupuesto está cerca del límite',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // ── Exchange rate alert ───────────────────────────────────────────────────
  Future<void> showExchangeAlert({
    required String from,
    required String to,
    required double rate,
    required String condition,
  }) async {
    await _plugin.show(
      2000,
      '💱 Alerta de Cambio: $from/$to',
      'La tasa llegó a ${rate.toStringAsFixed(4)} (${condition == 'above' ? '↑ por encima' : '↓ por debajo'} de tu objetivo)',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'exchange_alerts',
          'Alertas de Tipo de Cambio',
          channelDescription: 'Notificaciones cuando el tipo de cambio alcanza tu objetivo',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // ── Cash reminder ─────────────────────────────────────────────────────────
  Future<void> showCashReminder(String withdrawalInfo) async {
    await _plugin.show(
      3000,
      '💵 Recordatorio de Efectivo',
      'Retiraste $withdrawalInfo — ¿ya registraste en qué lo usaste?',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'cash_reminders',
          'Recordatorios de Efectivo',
          channelDescription: 'Recordatorios para registrar gastos de efectivo',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // ── Daily reminder ────────────────────────────────────────────────────────
  Future<void> scheduleDailyReminder({required int hour, required int minute}) async {
    await _plugin.cancelAll();
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      9000,
      '📊 NomadLedger',
      '¿Registraste tus gastos de hoy?',
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Recordatorio Diario',
          channelDescription: 'Recordatorio diario para registrar gastos',
          importance: Importance.defaultImportance,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelDailyReminder() async {
    await _plugin.cancel(9000);
  }

  // ── Goal achieved ─────────────────────────────────────────────────────────
  Future<void> showGoalAchieved(String goalName) async {
    await _plugin.show(
      4000,
      '🎉 ¡Meta alcanzada!',
      '¡Lograste tu meta "$goalName"! Sigue así.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'goal_achieved',
          'Metas Alcanzadas',
          channelDescription: 'Notificaciones cuando alcanzas una meta financiera',
          importance: Importance.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // ── Trip over budget ──────────────────────────────────────────────────────
  Future<void> showTripOverBudget(String tripName, double exceeded) async {
    await _plugin.show(
      5000,
      '✈️ Viaje: $tripName',
      'Superaste el presupuesto por \$${exceeded.toStringAsFixed(2)}',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'trip_budget',
          'Presupuesto de Viaje',
          channelDescription: 'Alertas de presupuesto durante un viaje activo',
          importance: Importance.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
