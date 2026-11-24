import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final class ProbeFailure implements Exception {
  const ProbeFailure(this.message);
  final String message;
}

final class ProbeCapabilities {
  const ProbeCapabilities({
    required this.platform,
    required this.timeZone,
    required this.notifications,
    required this.exactAlarms,
    required this.fullScreen,
  });
  final String platform;
  final String timeZone;
  final bool notifications;
  final bool exactAlarms;
  final bool fullScreen;
}

abstract interface class ProbeServices {
  Future<ProbeCapabilities> initialize(void Function(String action) onAction);
  Future<ProbeCapabilities> capabilities();
  Future<void> requestNotifications();
  Future<void> requestExactAlarms();
  Future<void> requestFullScreen();
  Future<void> schedule(DateTime whenUtc);
  Future<int> pendingCount();
  Future<int> activeCount();
  Future<void> cancel();
  Future<void> speak();
  Future<void> playAlert();
  Future<void> stopAudio();
  Future<void> requestCall(String number, {required bool direct});
  Future<void> dispose();
}

/// Somente integrações reais. Implementações substitutas existem apenas em testes.
final class NativeProbeServices implements ProbeServices {
  static const notificationId = 62001;
  static const notificationPayload = 'cuidarbem-platform-probe:v1';
  static const _bridge = MethodChannel('local.cuidarbem/platform_probe');
  final _notifications = FlutterLocalNotificationsPlugin();
  final _tts = FlutterTts();
  final _audio = AudioPlayer();
  bool _speechRequested = false;
  bool _soundRequested = false;
  int _audioGeneration = 0;

  AndroidFlutterLocalNotificationsPlugin? get _android => _notifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<ProbeCapabilities> initialize(
    void Function(String action) onAction,
  ) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw const ProbeFailure('Este diagnóstico requer Android ou iOS.');
    }
    tz_data.initializeTimeZones();
    final caps = await capabilities();
    tz.setLocalLocation(tz.getLocation(caps.timeZone));
    final result = await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_cuidarbem'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == notificationPayload) {
          onAction(response.actionId ?? 'open');
        }
      },
    );
    if (result == false && Platform.isAndroid) {
      throw const ProbeFailure(
        'Não foi possível inicializar notificações neste aparelho.',
      );
    }
    final launch = await _notifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true &&
        launch?.notificationResponse?.payload == notificationPayload) {
      onAction(launch?.notificationResponse?.actionId ?? 'open');
    }
    return capabilities();
  }

  @override
  Future<ProbeCapabilities> capabilities() async {
    final values = await _bridge.invokeMapMethod<String, dynamic>(
      'capabilities',
    );
    final zone = values?['timeZone'] as String?;
    if (zone == null || zone.isEmpty) {
      throw const ProbeFailure(
        'Não foi possível identificar o fuso do aparelho.',
      );
    }
    final enabled = Platform.isAndroid
        ? await _android?.areNotificationsEnabled() == true
        : (await _notifications
                      .resolvePlatformSpecificImplementation<
                        IOSFlutterLocalNotificationsPlugin
                      >()
                      ?.checkPermissions())
                  ?.isEnabled ==
              true;
    return ProbeCapabilities(
      platform: Platform.isAndroid ? 'Android' : 'iOS',
      timeZone: zone,
      notifications: enabled,
      exactAlarms:
          Platform.isAndroid &&
          await _android?.canScheduleExactNotifications() == true,
      fullScreen: values?['fullScreen'] == true,
    );
  }

  @override
  Future<void> requestNotifications() async {
    if (Platform.isAndroid) {
      await _android?.requestNotificationsPermission();
    } else {
      await _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true, badge: false);
    }
  }

  @override
  Future<void> requestExactAlarms() async {
    if (!Platform.isAndroid) {
      throw const ProbeFailure(
        'Alarmes exatos do Android não se aplicam ao iOS.',
      );
    }
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> requestFullScreen() async {
    if (!Platform.isAndroid) {
      throw const ProbeFailure(
        'No iOS a apresentação usa as notificações do sistema. AlarmKit exige prova específica.',
      );
    }
    await _android?.requestFullScreenIntentPermission();
  }

  @override
  Future<void> schedule(DateTime whenUtc) async {
    if (!whenUtc.isUtc || !whenUtc.isAfter(DateTime.now().toUtc())) {
      throw const ProbeFailure('Escolha um instante futuro em UTC.');
    }
    final caps = await capabilities();
    if (!caps.notifications) {
      throw const ProbeFailure('Autorize notificações antes de agendar.');
    }
    await _notifications.zonedSchedule(
      id: notificationId,
      scheduledDate: tz.TZDateTime.from(whenUtc, tz.local),
      title: 'CuidarBem: teste de alarme',
      body: 'Este é um teste técnico. Nenhum medicamento foi agendado.',
      payload: notificationPayload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'cuidarbem_probe_alarm_v1',
          'Testes de alarme CuidarBem',
          channelDescription: 'Diagnóstico local; não contém dados de saúde.',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: caps.fullScreen,
          visibility: NotificationVisibility.private,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('cuidarbem_alert'),
          actions: const [
            AndroidNotificationAction(
              'open',
              'Abrir teste',
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: caps.exactAlarms
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<int> pendingCount() async =>
      (await _notifications.pendingNotificationRequests()).length;

  @override
  Future<int> activeCount() async =>
      (await _notifications.getActiveNotifications()).length;

  @override
  Future<void> cancel() => _notifications.cancel(id: notificationId);

  @override
  Future<void> speak() async {
    await stopAudio();
    final generation = _audioGeneration;
    final voices = await _tts.getVoices;
    Map<String, String>? selected;
    if (voices is List) {
      for (final voice in voices) {
        if (voice is Map &&
            (voice['locale'] as String?)?.replaceAll('_', '-').toLowerCase() ==
                'pt-br' &&
            (!Platform.isAndroid || voice['network_required'] == '0')) {
          selected = {
            'name': '${voice['name']}',
            'locale': '${voice['locale']}',
          };
          break;
        }
      }
    }
    if (selected == null) {
      throw const ProbeFailure(
        'Não há voz pt-BR offline disponível. Instale-a nas configurações de texto para fala do aparelho.',
      );
    }
    await _tts.setVoice(selected);
    await _tts.setSpeechRate(0.4);
    if (generation != _audioGeneration) {
      throw const ProbeFailure(
        'Teste de voz interrompido pela mudança de tela ou estado do aplicativo.',
      );
    }
    _speechRequested = true;
    final result = await _tts.speak(
      'CuidarBem. Este é um teste de voz. Não é um lembrete de medicamento.',
    );
    if (result != 1) {
      throw const ProbeFailure(
        'O sintetizador não aceitou a solicitação de voz.',
      );
    }
  }

  @override
  Future<void> playAlert() async {
    await stopAudio();
    final generation = _audioGeneration;
    await _audio.setSource(AssetSource('alert.wav'));
    if (generation != _audioGeneration) {
      throw const ProbeFailure(
        'Teste de som interrompido pelo estado do aplicativo.',
      );
    }
    _soundRequested = true;
    await _audio.resume();
  }

  @override
  Future<void> stopAudio() async {
    _audioGeneration++;
    await Future.wait([
      if (_speechRequested)
        _tts.stop().then((_) {
          _speechRequested = false;
        }),
      if (_soundRequested)
        _audio.stop().then((_) {
          _soundRequested = false;
        }),
    ]);
  }

  @override
  Future<void> requestCall(String number, {required bool direct}) async {
    final normalized = number.trim();
    if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(normalized)) {
      throw const ProbeFailure(
        'Informe um número de teste autorizado, com DDD. Não use números de emergência.',
      );
    }
    try {
      await playAlert();
      final opened = await _bridge.invokeMethod<bool>('requestCall', {
        'number': normalized,
        'direct': direct,
      });
      if (opened != true) {
        throw const ProbeFailure(
          'O sistema não abriu a solicitação de chamada.',
        );
      }
    } finally {
      await stopAudio();
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await stopAudio();
    } finally {
      await _audio.dispose();
    }
  }
}
