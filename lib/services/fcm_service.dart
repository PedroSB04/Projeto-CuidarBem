import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'clinical_service.dart';
import 'firebase_environment.dart';
import 'firestore_service.dart';
import '../application/session_cubit.dart';
import 'notification_service.dart';

/// Tokens não são armazenados no perfil nem em logs. Modo demo nunca inicia FCM.
class FcmService extends ChangeNotifier {
  FcmService(this.service, this.notifications);
  final ClinicalService service;
  final NotificationService notifications;
  final secure = const FlutterSecureStorage();
  String status = useFirebaseEmulators
      ? 'Avisos automáticos neste celular indisponíveis. Consulte os avisos no acompanhamento.'
      : 'Avisos neste celular desativados.';
  String? _actor;
  bool enabled = false, busy = false, _disposed = false, _stopping = false;
  Future<void>? _enabling;
  StreamSubscription<String>? _tokens;
  StreamSubscription<RemoteMessage>? _messages, _opened;
  Future<void> _tail = Future.value();
  Future<String> _installation() async {
    var id = await secure.read(key: 'push_installation');
    if (id == null) {
      id = operationId();
      await secure.write(key: 'push_installation', value: id);
    }
    return id;
  }

  void _update(String message) {
    status = message;
    if (!_disposed) notifyListeners();
  }

  Future<void> synchronize(String actor, String role) async {
    if (_disposed || service.currentActor != actor) return;
    if (_actor != actor) {
      _actor = actor;
      await _tokens?.cancel();
      await _messages?.cancel();
      await _opened?.cancel();
      enabled = false;
    }
    await _enabling;
    if (_disposed || _actor != actor) return;
    if (useFirebaseEmulators ||
        role != 'Cuidador' ||
        service.currentActor != actor) {
      return;
    }
    if (await secure.read(key: 'push_enabled:$actor') == 'true') {
      await _enable(actor, request: false);
    }
  }

  Future<void> enable() async {
    if (busy || useFirebaseEmulators) return;
    final actor = service.currentActor;
    if (actor == null) return;
    await _enable(actor, request: true);
  }

  Future<void> _enable(String actor, {required bool request}) => _enabling ??=
      _prepare(actor, request: request).whenComplete(() => _enabling = null);
  Future<void> _prepare(String actor, {required bool request}) async {
    if (_stopping) return;
    busy = true;
    _update('Preparando avisos…');
    try {
      final messaging = FirebaseMessaging.instance;
      final permission = request
          ? await messaging.requestPermission(
              alert: true,
              badge: false,
              sound: true,
            )
          : await messaging.getNotificationSettings();
      if (![
        AuthorizationStatus.authorized,
        AuthorizationStatus.provisional,
      ].contains(permission.authorizationStatus)) {
        _update(
          'Permita notificações nas configurações do celular para receber avisos.',
        );
        return;
      }
      if (Platform.isIOS && await messaging.getAPNSToken() == null) {
        _update(
          'O registro Apple ainda não está disponível. Tente novamente em instantes.',
        );
        return;
      }
      await messaging.setAutoInitEnabled(true);
      await notifications.initialize();
      // Admin 13.7 envia para registration tokens; não aceita o campo FID novo.
      // Manter o protocolo documentado de tokens até migrar ambos os lados juntos.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null || service.currentActor != actor || _actor != actor) {
        return;
      }
      await secure.write(key: 'push_enabled:$actor', value: 'true');
      await _register(actor, token);
      enabled = true;
      await _tokens?.cancel();
      await _messages?.cancel();
      await _opened?.cancel();
      // ignore: deprecated_member_use
      _tokens = messaging.onTokenRefresh.listen((token) {
        _tail = _tail
            .then((_) async {
              if (enabled && _actor == actor && service.currentActor == actor) {
                await _register(actor, token);
              }
            })
            .catchError((Object _) {
              _update(
                'Não foi possível renovar os avisos. Abra o app para tentar novamente.',
              );
            });
      });
      _messages = FirebaseMessaging.onMessage.listen((message) {
        if (enabled &&
            service.currentActor == actor &&
            message.data.containsKey('event')) {
          unawaited(notifications.showCareUpdate().catchError((Object _) {}));
          _update('Novo aviso recebido. Confira o acompanhamento.');
        }
      });
      _opened = FirebaseMessaging.onMessageOpenedApp.listen((_) {
        if (service.currentActor == actor) {
          _update('Confira os avisos no acompanhamento.');
        }
      });
      await messaging.getInitialMessage(); // Conteúdo não é confiável para conceder acesso ou alterar dados.
      _update(
        'Avisos ativados neste celular. A entrega depende da conexão e do sistema.',
      );
    } catch (_) {
      _update(
        'Não foi possível ativar os avisos. Confira a conexão e a configuração do serviço.',
      );
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _register(String actor, String token) async {
    if (service.currentActor != actor) {
      throw const SafeFailure('Entre novamente na conta de origem.');
    }
    await service.call('updateDevice', {
      'originActor': actor,
      'installation': await _installation(),
      'enabled': true,
      'token': token,
      'platform': Platform.isIOS ? 'ios' : 'android',
    });
  }

  Future<void> disableForLogout(String actor) async {
    if (useFirebaseEmulators) return;
    // Falha na remoção bloqueia logout; não deixar associação antiga silenciosamente ativa.
    _stopping = true;
    try {
      await _enabling;
      if (await secure.read(key: 'push_enabled:$actor') != 'true') return;
      enabled = false;
      await _tokens?.cancel();
      await _messages?.cancel();
      await _opened?.cancel();
      await _tail;
      await service.call('updateDevice', {
        'originActor': actor,
        'installation': await _installation(),
        'enabled': false,
      });
      await FirebaseMessaging.instance.setAutoInitEnabled(false);
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
      await secure.delete(key: 'push_enabled:$actor');
      enabled = false;
      await _tokens?.cancel();
      await _messages?.cancel();
      await _opened?.cancel();
      _update('Avisos desativados neste celular.');
    } catch (_) {
      throw const SafeFailure(
        'Não foi possível remover os avisos deste celular. Confira a conexão antes de sair.',
      );
    } finally {
      _stopping = false;
    }
  }

  Future<void> disable() async {
    final actor = service.currentActor;
    if (actor == null || busy) return;
    busy = true;
    try {
      await disableForLogout(actor);
      _update('Avisos desativados neste celular.');
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> close() async {
    _disposed = true;
    _stopping = true;
    await _enabling;
    enabled = false;
    await _tokens?.cancel();
    await _messages?.cancel();
    await _opened?.cancel();
    await _tail;
    super.dispose();
  }
}
