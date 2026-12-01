import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/consulta_model.dart';
import '../services/appointment_service.dart';
import '../services/appointment_alarm_coordinator.dart';
import '../services/clinical_store.dart';
import 'dose_sync.dart';

class AppointmentState {
  const AppointmentState({
    this.items = const [],
    this.online = false,
    this.busy = false,
    this.message,
  });
  final List<ConsultaModel> items;
  final bool online, busy;
  final String? message;
}

class AppointmentCubit extends Cubit<AppointmentState> {
  AppointmentCubit(
    this.actor,
    this.elder,
    this.local,
    this.repository, {
    this.alarms,
  }) : super(const AppointmentState());
  final String actor, elder;
  final ClinicalStore local;
  final AppointmentRepository repository;
  final AppointmentAlarmCoordinator? alarms;
  StreamSubscription<void>? _events;
  Timer? _timer;
  Future<void>? _refreshing;
  bool _closing = false;
  String get cacheKey => 'appointments:$elder';
  Future<void> start() async {
    try {
      await _start();
    } catch (_) {
      if (!_closing) {
        emit(
          const AppointmentState(
            message: 'Não foi possível abrir a agenda com segurança. Tente novamente.',
          ),
        );
      }
    }
  }

  Future<void> _start() async {
    final cache = await local.read(cacheKey);
    if (_closing) return;
    if (cache != null) {
      emit(
        AppointmentState(
          items: (cache['items'] as List)
              .map((a) => ConsultaModel(Map<String, dynamic>.from(a as Map)))
              .toList(),
          message: 'Dados guardados neste celular; aguardando atualização.',
        ),
      );
    }
    _events = repository
        .changes(elder)
        .listen((_) => refresh(), onError: (_) => refresh());
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
    await refresh();
  }

  Future<void> refresh() => _closing
      ? Future.value()
      : _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  Future<void> _refresh() async {
    var items = state.items;
    bool online = false;
    String? message;
    try {
      if (repository.currentActor != actor) {
        throw const ClinicalFailure('permission-denied');
      }
      items = await repository.fetch(elder);
      if (_closing || repository.currentActor != actor) return;
      await local.write(cacheKey, {
        'items': items.map((a) => a.data).toList(),
        'receivedAt': DateTime.now().toUtc().toIso8601String(),
      });
      online = true;
      if (actor == elder) {
        try {
          await alarms?.reconcile(local, items);
        } catch (_) {
          message = 'Agenda atualizada. Não foi possível preparar os lembretes; confira as permissões.';
        }
      }
    } on ClinicalFailure catch (e) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        await local.remove(cacheKey);
        items = [];
        if (actor == elder) {
          try {
            await alarms?.reconcile(local, []);
          } catch (_) {}
        }
        message = 'Acesso à agenda indisponível. Os dados guardados deste acompanhamento foram removidos.';
      } else {
        message = 'Sem atualização do servidor. Os dados guardados podem estar desatualizados.';
      }
    } catch (_) {
      message =
          'Não foi possível atualizar a agenda. Confira acesso e conexão.';
    }
    if (!_closing) {
      emit(AppointmentState(items: items, online: online, message: message));
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _timer?.cancel();
    await _events?.cancel();
    await _refreshing;
    return super.close();
  }
}
