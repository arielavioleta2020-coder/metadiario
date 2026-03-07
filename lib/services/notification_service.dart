import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Inicialización completa (llamar en main.dart)
  Future<void> init() async {
    debugPrint('🟡 1. Iniciando NotificationService.init()');

    // 1. Inicializar timezone y establecer zona local del dispositivo
    tz.initializeTimeZones();
    debugPrint('🟢 2. Timezones inicializadas');

    try {
      final String timeZoneName = await _getDeviceTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      debugPrint('🟢 3. Zona horaria establecida: ${tz.local}');
    } catch (e) {
      debugPrint('Error configurando zona horaria: $e');
      tz.setLocalLocation(tz.getLocation('America/Mexico_City')); // fallback
      debugPrint('🟡 3. Usando zona horaria fallback: America/Mexico_City');
    }

    // 2. Configuración de Android
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // 3. Configuración de iOS
    final DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // 4. Configuración global
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    // 5. Inicializar el plugin
    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        debugPrint('Notificación tocada: ${response.payload}');
      },
    );
    debugPrint('🟢 4. Plugin inicializado');

    // 6. Crear canal de notificaciones (Android 8+)
    debugPrint('🟡 5. Creando canal de notificaciones...');
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'Notificaciones importantes',
      description: 'Canal para recordatorios de hábitos',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    debugPrint('🟢 6. Canal creado (o ya existía)');

    // 7. Solicitar permisos de notificación (Android 13+)
    await _requestNotificationPermission();
    debugPrint('🟢 7. Permisos de notificación solicitados');

    // 8. Solicitar permiso de alarmas exactas (Android 12+)
    await requestExactAlarmPermission();
    debugPrint('🟢 8. Permisos de alarma exacta solicitados');
  }

  // Obtener zona horaria del dispositivo (método auxiliar)
  Future<String> _getDeviceTimezone() async {
    // Por simplicidad, usa una zona fija; en producción puedes usar flutter_native_timezone
    return 'America/Mexico_City';
  }

  // Solicitar permiso de notificaciones (Android 13+)
  Future<void> _requestNotificationPermission() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  // Solicitar permiso para alarmas exactas
  Future<bool> requestExactAlarmPermission() async {
    if (await Permission.scheduleExactAlarm.isGranted) {
      return true;
    }
    final status = await Permission.scheduleExactAlarm.request();
    return status.isGranted;
  }

  // Programa una notificación diaria a una hora específica
  Future<void> scheduleDailyHabitNotification({
    required int habitId,
    required String habitName,
    required TimeOfDay time,
  }) async {
    // Asegurar permisos
    if (!await requestExactAlarmPermission()) {
      debugPrint('Permiso de alarma exacta no concedido');
      return;
    }

    // Calcular próxima fecha de disparo en la zona local
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      habitId,
      'Recordatorio de hábito',
      'Es hora de "$habitName"',
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'high_importance_channel',
          'Notificaciones importantes',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          sound: 'default.wav',
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exact,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    final hourStr = time.hour.toString().padLeft(2, '0');
    final minuteStr = time.minute.toString().padLeft(2, '0');
    debugPrint('✅ Notificación programada para hábito $habitId a las $hourStr:$minuteStr');
  }

  // NOTIFICACIÓN INMEDIATA PARA PRUEBAS
  Future<void> showImmediateNotification() async {
    debugPrint('🟡 Ejecutando showImmediateNotification()');
    try {
      await _flutterLocalNotificationsPlugin.show(
        9999,
        '🔔 Prueba inmediata',
        'Si ves esto, las notificaciones funcionan',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'Notificaciones importantes',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
      debugPrint('✅ Notificación inmediata enviada correctamente');
    } catch (e) {
      debugPrint('❌ Error en showImmediateNotification: $e');
    }
  }

  // Cancelar una notificación específica
  Future<void> cancelHabitNotification(int habitId) async {
    await _flutterLocalNotificationsPlugin.cancel(habitId);
    debugPrint('❌ Notificación cancelada para hábito $habitId');
  }

  // Cancelar todas
  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
    debugPrint('❌ Todas las notificaciones canceladas');
  }
}