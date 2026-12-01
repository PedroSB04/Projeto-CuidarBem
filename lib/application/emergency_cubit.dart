import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/emergency_contact.dart';
import '../services/clinical_store.dart';
import '../services/emergency_repository.dart';
import '../services/firestore_service.dart';
import '../services/sos_platform.dart';
import 'dose_sync.dart';

class EmergencyState {
  const EmergencyState({
    this.contact,
    this.online = false,
    this.busy = false,
    this.message,
    this.capabilities = const SosCapabilities(),
  });
  final EmergencyContact? contact;
  final bool online, busy;
  final String? message;
  final SosCapabilities capabilities;
}

class EmergencyCubit extends Cubit<EmergencyState> {
  EmergencyCubit({
    required this.actor,
    required this.elder,
    required this.openStore,
    required this.repository,
    required this.platform,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now,
       super(const EmergencyState());
  final String actor, elder;
  final Future<ClinicalStore> Function() openStore;
  final EmergencyRepository repository;
  final SosPlatform platform;
  final DateTime Function() clock;
  EmergencyContact? _contact;
  SosCapabilities _capabilities = const SosCapabilities();
  bool _online = false, _acting = false, _closing = false, foreground = true;
  String? _message, _opId, _payload;
  int _generation = 0;
  DateTime? _lastCall;
  Future<void>? _refreshing;
  StreamSubscription<void>? _events;
  Timer? _timer;
  String get cacheKey => 'emergency:$elder';
  void _publish() {
    if (!_closing) {
      emit(
        EmergencyState(
          contact: _contact,
          online: _online,
          busy: _acting,
          message: _message,
          capabilities: _capabilities,
        ),
      );
    }
  }

  Future<void> start() async {
    try {
      final data = await (await openStore()).read(cacheKey);
      if (_closing) return;
      if (data != null) {
        _contact = EmergencyContact.fromMap(data);
        _publish();
      }
      _events = repository
          .changes(elder)
          .listen((_) => refresh(), onError: (_) => refresh());
      _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
      await refresh();
    } catch (_) {
      _message = 'Não foi possível carregar o contato com segurança. Atualize para tentar novamente.';
      _publish();
    }
  }

  Future<void> refresh() => _closing
      ? Future.value()
      : _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  Future<void> _refresh() async {
    try {
      if (repository.currentActor != actor) {
        throw const ClinicalFailure('permission-denied');
      }
      final contact = await repository.fetch(elder);
      if (_closing || repository.currentActor != actor) return;
      if (_contact?.version != contact?.version ||
          _contact?.number != contact?.number) {
        _generation++;
      }
      _contact = contact;
      _online = true;
      final store = await openStore();
      if (contact == null) {
        await store.remove(cacheKey);
      } else {
        await store.write(cacheKey, contact.toMap());
      }
    } on ClinicalFailure catch (e) {
      _online = false;
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        _generation++;
        _contact = null;
        await (await openStore()).remove(cacheKey);
        _message = 'Acesso ao contato encerrado. Os dados guardados deste acompanhamento foram removidos.';
      }
    } catch (_) {
      _online = false;
    }
    try {
      _capabilities = await platform.capabilities().timeout(
        const Duration(seconds: 3),
      );
    } catch (_) {
      _capabilities = const SosCapabilities();
    }
    _publish();
  }

  Future<void> requestPermission() async {
    if (_acting ||
        _closing ||
        actor != elder ||
        repository.currentActor != actor ||
        !foreground) {
      return;
    }
    _acting = true;
    _publish();
    try {
      final allowed = await platform.requestDirectPermission();
      _capabilities = await platform.capabilities();
      _message = allowed
          ? 'Permissão de chamada direta concedida. Nenhuma ligação foi feita.'
          : 'Permissão não concedida. O SOS usará o discador quando disponível.';
    } catch (_) {
      _message = 'Não foi possível configurar chamada direta neste aparelho. Use o discador quando disponível.';
    } finally {
      _acting = false;
      _publish();
    }
  }

  Future<void> signalOnly() async {
    if (_acting ||
        _closing ||
        repository.currentActor != actor ||
        !foreground) {
      return;
    }
    _acting = true;
    _publish();
    try {
      _message = await platform.signal()
          ? 'Sinal local solicitado. Nenhuma ligação foi feita.'
          : 'Sinal não reproduzido: áudio ocupado ou leitura de tela ativa. Nenhuma ligação foi feita.';
    } catch (_) {
      _message =
          'Não foi possível reproduzir o sinal. Nenhuma ligação foi feita.';
    } finally {
      _acting = false;
      _publish();
    }
  }

  Future<void> stopSignal() async {
    try {
      await platform.stopSignal();
    } catch (_) {}
  }

  Future<void> trigger({bool dialOnly = false}) async {
    if (_acting || _closing) return;
    final contact = _contact;
    if (actor != elder ||
        repository.currentActor != actor ||
        !foreground ||
        contact?.active != true) {
      _message =
          'Nenhum contato SOS disponível nesta conta. Confira a configuração.';
      _publish();
      return;
    }
    if (_lastCall != null &&
        !clock().difference(_lastCall!).isNegative &&
        clock().difference(_lastCall!) < const Duration(seconds: 10)) {
      _message =
          'Solicitação recente. Confira o telefone antes de tentar novamente.';
      _publish();
      return;
    }
    _acting = true;
    final generation = _generation;
    _publish();
    try {
      // Sem acesso à rede no caminho de emergência; revalidar conta após o som.
      _capabilities = await platform.capabilities().timeout(
        const Duration(seconds: 3),
      );
      if (!_capabilities.canDial) {
        _message = 'Telefonia indisponível neste aparelho. Use o número do contato em outro telefone.';
        return;
      }
      if (!_capabilities.screenReader) {
        try {
          await platform.signal().timeout(const Duration(seconds: 2));
        } catch (_) {}
      }
      if (_closing ||
          generation != _generation ||
          repository.currentActor != actor ||
          !foreground) {
        return;
      }
      _lastCall = clock();
      final result = await platform
          .call(
            contact!.number!,
            direct: !dialOnly && _capabilities.directPermission,
          )
          .timeout(const Duration(seconds: 5));
      _message = switch (result) {
        'direct_requested' => 'Solicitação de ligação enviada ao Android. Isso não confirma atendimento pelo contato.',
        'dialer_opened' =>
          'Discador aberto. Confirme a ligação no aplicativo de telefone.',
        _ => 'Não foi possível confirmar a abertura. Confira o aplicativo de telefone antes de repetir.',
      };
    } on PlatformException catch (e) {
      if ([
        'permission_denied',
        'unavailable',
        'busy',
        'invalid_number',
      ].contains(e.code)) {
        _lastCall = null;
      }
      _message = switch (e.code) {
        'permission_denied' => 'Chamada direta sem permissão. Use “Abrir discador” ou configure a permissão.',
        'busy' =>
          'Telefonia ocupada. Confira se já existe uma ligação em andamento.',
        'invalid_number' =>
          'Telefone inválido. Solicite a correção do contato.',
        _ => 'Não foi possível abrir a telefonia. Confira o número e use outro telefone se necessário.',
      };
    } catch (_) {
      _message = 'Não foi possível confirmar a abertura. Confira o aplicativo de telefone antes de repetir.';
    } finally {
      _acting = false;
      _publish();
    }
  }

  Future<void> configure({String? number, bool clear = false}) async {
    if (_acting || _closing) return;
    if (repository.currentActor != actor) {
      throw const ClinicalFailure('unauthenticated');
    }
    final phone = clear ? null : normalizeEmergencyPhone(number ?? '');
    final payload = '$clear|$phone|${_contact?.version ?? 0}';
    if (_payload != payload) {
      _opId = operationId();
      _payload = payload;
    }
    _acting = true;
    _publish();
    try {
      final data = {
        'elder': elder,
        'expectedVersion': _contact?.version ?? 0,
        'opId': _opId,
        'originActor': actor,
        if (!clear) 'phone': phone,
      };
      if (clear) {
        await repository.clear(data);
      } else {
        await repository.save(data);
      }
      _message = clear ? 'Remoção confirmada pelo servidor.' : 'Contato confirmado pelo servidor. O idoso precisa sincronizar para receber a alteração.';
      await refresh();
    } finally {
      _acting = false;
      _publish();
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _generation++;
    _timer?.cancel();
    await _events?.cancel();
    await stopSignal();
    await _refreshing;
    return super.close();
  }
}
