import 'package:flutter_bloc/flutter_bloc.dart';

import 'probe_services.dart';

final class ProbeState {
  const ProbeState({
    this.capabilities,
    this.busy = false,
    this.ready = false,
    this.page = 0,
    this.message = 'Preparando diagnóstico local…',
    this.scheduledAt,
    this.alarmOpened = false,
  });
  final ProbeCapabilities? capabilities;
  final bool busy;
  final bool ready;
  final int page;
  final String message;
  final DateTime? scheduledAt;
  final bool alarmOpened;

  ProbeState copyWith({
    ProbeCapabilities? capabilities,
    bool? busy,
    bool? ready,
    int? page,
    String? message,
    DateTime? scheduledAt,
    bool clearAlarm = false,
    bool? alarmOpened,
  }) => ProbeState(
    capabilities: capabilities ?? this.capabilities,
    busy: busy ?? this.busy,
    ready: ready ?? this.ready,
    page: page ?? this.page,
    message: message ?? this.message,
    scheduledAt: clearAlarm ? null : (scheduledAt ?? this.scheduledAt),
    alarmOpened: alarmOpened ?? this.alarmOpened,
  );
}

final class ProbeCubit extends Cubit<ProbeState> {
  ProbeCubit(this.services, {DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc()),
      super(const ProbeState());
  final ProbeServices services;
  final DateTime Function() _clock;

  Future<void> _perform(Future<void> Function() operation) async {
    if (isClosed || state.busy) return;
    emit(state.copyWith(busy: true));
    try {
      await operation();
    } on ProbeFailure catch (error) {
      if (!isClosed) emit(state.copyWith(message: error.message));
    } catch (_) {
      // Não expor número telefônico, dados de plataforma ou stack traces na UI.
      if (!isClosed) {
        emit(
          state.copyWith(
            message:
                'O teste não foi concluído. Verifique as permissões e tente novamente.',
          ),
        );
      }
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }

  Future<void> initialize() => _perform(() async {
    final caps = await services.initialize((_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            alarmOpened: true,
            page: 0,
            message:
                'Alarme de teste aberto. A leitura em voz pode ser acionada abaixo.',
          ),
        );
      }
    });
    if (!isClosed) {
      emit(
        state.copyWith(
          capabilities: caps,
          ready: true,
          message:
              'Diagnóstico pronto. Autorize cada recurso antes de testá-lo.',
        ),
      );
    }
  });

  Future<void> refresh() => _perform(() async {
    final caps = await services.capabilities();
    if (!isClosed) emit(state.copyWith(capabilities: caps));
  });

  Future<void> authorize(String permission) => _perform(() async {
    switch (permission) {
      case 'notifications':
        await services.requestNotifications();
      case 'exact':
        await services.requestExactAlarms();
      case 'fullScreen':
        await services.requestFullScreen();
      default:
        throw const ProbeFailure('Permissão desconhecida.');
    }
    final caps = await services.capabilities();
    if (!isClosed) {
      emit(
        state.copyWith(
          capabilities: caps,
          message: 'Permissões consultadas novamente. Confira o estado acima.',
        ),
      );
    }
  });

  Future<void> schedule({bool snooze = false}) => _perform(() async {
    final when = _clock().add(Duration(minutes: snooze ? 15 : 1));
    await services.schedule(when);
    final caps = await services.capabilities();
    if (!isClosed) {
      emit(
        state.copyWith(
          capabilities: caps,
          scheduledAt: when,
          alarmOpened: false,
          message: caps.platform == 'Android' && !caps.exactAlarms
              ? 'Teste agendado em modo aproximado: alarme exato não autorizado.'
              : 'Teste agendado no sistema. Isso ainda não comprova o disparo.',
        ),
      );
    }
  });

  Future<void> cancel() => _perform(() async {
    await services.cancel();
    await services.stopAudio();
    if (!isClosed) {
      emit(
        state.copyWith(
          clearAlarm: true,
          alarmOpened: false,
          message:
              'Teste cancelado e áudio interrompido. Nenhuma dose foi registrada.',
        ),
      );
    }
  });

  Future<void> voice() => _perform(() async {
    await services.speak();
    if (!isClosed) {
      emit(
        state.copyWith(
          message:
              'Solicitação de voz aceita. Confirme manualmente se foi audível.',
        ),
      );
    }
  });

  Future<void> sound() => _perform(() async {
    await services.playAlert();
    if (!isClosed) {
      emit(
        state.copyWith(
          message:
              'Reprodução solicitada. Confirme manualmente se foi audível.',
        ),
      );
    }
  });

  Future<void> suspendAudio() async {
    try {
      await services.stopAudio();
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            message: 'Não foi possível confirmar a interrupção do áudio.',
          ),
        );
      }
    }
  }

  Future<void> stopAudio() => _perform(() async {
    await services.stopAudio();
    if (!isClosed) emit(state.copyWith(message: 'Áudio interrompido.'));
  });

  Future<void> call(
    String number, {
    required bool direct,
  }) => _perform(() async {
    await services.requestCall(number, direct: direct);
    if (!isClosed) {
      emit(
        state.copyWith(
          message:
              'Solicitação enviada ao sistema. A conexão da chamada não foi verificada.',
        ),
      );
    }
  });

  void navigate(int delta) {
    final next = state.page + delta;
    if (!isClosed && !state.busy && next >= 0 && next < 3) {
      emit(state.copyWith(page: next));
    }
  }

  @override
  Future<void> close() async {
    await super.close();
    await services.dispose();
  }
}
