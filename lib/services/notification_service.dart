import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

class NotificationCapabilities {
  const NotificationCapabilities(
    this.enabled,
    this.exact, [
    this.fullScreen = false,
  ]);
  final bool enabled, exact, fullScreen;
}

/// O armazenamento nativo recebe somente texto genérico e um token opaco.
class NotificationService {
  final plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;
  void Function(String)? onOpen;
  String? launchToken;
  Future<void> initialize() => _initializing ??= _initialize();
  Future<void> _initialize() async {
    data.initializeTimeZones();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_cuidarbem'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        if (r.payload != null) onOpen?.call(r.payload!);
      },
    );
    final launch = await plugin.getNotificationAppLaunchDetails();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        'care_updates',
        'Avisos de acompanhamento',
        importance: Importance.high,
      ),
    );
    if (launch?.didNotificationLaunchApp == true) {
      launchToken = launch?.notificationResponse?.payload;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get android => plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  Future<NotificationCapabilities> capabilities() async {
    await initialize();
    if (Platform.isAndroid) {
      return NotificationCapabilities(
        await android?.areNotificationsEnabled() == true,
        await android?.canScheduleExactNotifications() == true,
        await const MethodChannel('local.cuidarbem/audio_guard')
                .invokeMethod<bool>('fullScreenAllowed') ==
            true,
      );
    }
    final permissions = await plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.checkPermissions();
    return NotificationCapabilities(permissions?.isEnabled == true, false);
  }

  Future<void> requestNotifications() async {
    await initialize();
    if (Platform.isAndroid) {
      await android?.requestNotificationsPermission();
    } else {
      await plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true, badge: false);
    }
  }

  Future<void> requestExact() async {
    if (Platform.isAndroid) await android?.requestExactAlarmsPermission();
  }

  Future<void> requestFullScreen() async {
    if (Platform.isAndroid) await android?.requestFullScreenIntentPermission();
  }

  Future<void> schedule(
    int id,
    String token,
    DateTime at, {
    required bool exact,
    bool fullScreen = false,
  }) => _schedule(id, token, at, exact: exact, fullScreen: fullScreen);

  Future<void> scheduleAppointment(
    int id,
    String token,
    DateTime at, {
    required bool exact,
  }) => _schedule(id, token, at, exact: exact, appointment: true);

  Future<void> _schedule(
    int id,
    String token,
    DateTime at, {
    required bool exact,
    bool fullScreen = false,
    bool appointment = false,
  }) async {
    await initialize();
    await plugin.zonedSchedule(
      id: id,
      title: 'CuidarBem: lembrete',
      body: 'Abra o aplicativo para consultar o seu lembrete.',
      payload: token,
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          appointment ? 'cuidarbem_agenda_v1' : 'cuidarbem_doses_v1',
          appointment ? 'Lembretes da agenda' : 'Lembretes de doses',
          channelDescription: 'Lembretes de saúde com conteúdo privado.',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          visibility: NotificationVisibility.private,
          fullScreenIntent: fullScreen,
          sound: RawResourceAndroidNotificationSound('cuidarbem_alert'),
          actions: [
            AndroidNotificationAction(
              'open',
              'Abrir lembrete',
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }

  Future<void> cancel(int id) => plugin.cancel(id: id);
  Future<void> showCareUpdate() async {
    await initialize();
    await plugin.show(
      id: -6001,
      title: 'CuidarBem: novo aviso',
      body: 'Há uma atualização no acompanhamento. Abra o aplicativo.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'care_updates',
          'Avisos de acompanhamento',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
      payload: 'care:update',
    );
  }

  Future<void> cancelAll() => plugin.cancelAll();
}
