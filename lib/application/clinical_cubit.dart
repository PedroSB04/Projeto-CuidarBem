import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/clinical_models.dart';
import '../services/clinical_store.dart';
import '../services/clinical_service.dart';
import '../services/firestore_service.dart';
import 'dose_sync.dart';
import 'session_cubit.dart';
import 'alarm_plan.dart';

class ClinicalState {
  const ClinicalState({
    this.snapshot,
    this.operations = const [],
    this.online = false,
    this.busy = false,
    this.message,
  });
  final ClinicalSnapshot? snapshot;
  final List<DoseOperation> operations;
  final bool online, busy;
  final String? message;
}

class ClinicalCubit extends Cubit<ClinicalState> {
  ClinicalCubit(
    this.actor,
    this.elder,
    this.local,
    this.service, {
    this.onLocalChange,
  }) : super(const ClinicalState()) {
    sync = DoseSync(actor, local, service);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }
  final String actor, elder;
  final Future<void> Function()? onLocalChange;
  final ClinicalStore local;
  final ClinicalService service;
  late final DoseSync sync;
  Timer? _timer;
  StreamSubscription<void>? _events;
  bool _working = false, _disposing = false;
  Future<void>? _refreshing;
  Future<void> start() async {
    final data = await local.read('elder:$elder');
    if (isClosed || _disposing) {
      return;
    }
    final operations = await local.operations();
    if (!isClosed && !_disposing) {
      emit(
        ClinicalState(
          snapshot: data == null ? null : ClinicalSnapshot.fromMap(data),
          operations: operations,
        ),
      );
    }
    if (isClosed || _disposing) {
      return;
    }
    _events = service
        .changes(elder)
        .listen((_) => refresh(), onError: (_) => refresh());
    await refresh();
  }

  Future<void> refresh() {
    if (_disposing || isClosed) return Future.value();
    return _refreshing ??= _refreshNow().whenComplete(() => _refreshing = null);
  }

  Future<void> _refreshNow() async {
    if (_working || isClosed) return;
    _working = true;
    var snapshot = state.snapshot;
    var online = false;
    String? message;
    try {
      if (service.currentActor != actor) {
        throw const ClinicalFailure('permission-denied');
      }
      await sync.sync();
      snapshot = await service.fetch(elder);
      // Renovação sob demanda. A rotina autônoma do servidor pertence à etapa 6.
      for (final med in snapshot.medications.where((m) => m['ativo'] == true)) {
        await service.call('refreshDoseWindow', {
          'elder': elder,
          'medId': med['id'],
          'expectedVersion': med['versao'],
        });
      }
      snapshot = await service.fetch(elder);
      if (_disposing || service.currentActor != actor) return;
      await local.write('elder:$elder', snapshot.toMap());
      online = true;
      try {
        await onLocalChange?.call();
      } catch (_) {
        message = 'Dados atualizados. Não foi possível preparar os lembretes; confira as permissões.';
      }
    } on ClinicalFailure catch (error) {
      if (error.code == 'permission-denied') {
        await local.remove('elder:$elder');
        snapshot = null;
        message = 'Acesso não autorizado. Os dados locais deste acompanhamento foram removidos. Revise as ações rejeitadas.';
      } else {
        message = 'Não foi possível atualizar. Registros pendentes continuam salvos neste celular; tente sincronizar novamente.';
      }
    } catch (_) {
      message = 'Não foi possível atualizar com segurança. As ações locais foram preservadas.';
    } finally {
      _working = false;
      if (!isClosed && !_disposing) {
        emit(
          ClinicalState(
            snapshot: snapshot,
            operations: await local.operations(),
            online: online,
            message: message,
          ),
        );
      }
    }
  }

  Future<void>? _action;
  Future<void> confirm(String dose, String action, String reason) => _action ??=
      _confirm(dose, action, reason).whenComplete(() => _action = null);
  Future<void> _confirm(String dose, String action, String reason) async {
    if (service.currentActor != actor) {
      throw const SafeFailure('Entre novamente na conta de origem.');
    }
    final id = operationId();
    int? snooze;
    if (action == 'adiado') {
      final record = state.snapshot?.doses
          .where((d) => d['id'] == dose)
          .firstOrNull;
      if (record == null) {
        throw const SafeFailure('Atualize a dose antes de adiar.');
      }
      try {
        snooze = nextSnooze(
          record,
          await local.operations(),
          DateTime.now().toUtc(),
        );
      } on FormatException catch (e) {
        throw SafeFailure(e.message);
      }
    }
    try {
      await local.enqueue(
        DoseOperation(
          actor: actor,
          id: id,
          data: {
            'elder': elder,
            'doseId': dose,
            'opId': id,
            'action': action,
            'declaredAt': DateTime.now().toUtc().toIso8601String(),
            'reason': reason,
            'snoozeNumber': ?snooze,
          },
        ),
      );
    } catch (_) {
      throw const SafeFailure(
        'Ação não foi registrada. Confira a fila e o armazenamento antes de tentar novamente.',
      );
    }
    if (!isClosed) {
      emit(
        ClinicalState(
          snapshot: state.snapshot,
          operations: await local.operations(),
          online: false,
          message:
              'Registro salvo neste celular. Aguardando sincronização.',
        ),
      );
    }
    try {
      await onLocalChange?.call();
    } catch (_) {
      if (!isClosed) {
        emit(
          ClinicalState(
            snapshot: state.snapshot,
            operations: await local.operations(),
            message: 'Ação salva. Não foi possível atualizar os lembretes; confira as permissões e tente prepará-los novamente.',
          ),
        );
      }
    }
    unawaited(refresh());
  }

  Future<void> review(String id) async {
    await local.mark(id, OperationStatus.reviewed);
    if (!isClosed) {
      emit(
        ClinicalState(
          snapshot: state.snapshot,
          operations: await local.operations(),
          online: state.online,
          message: 'Rejeição reconhecida. A dose não foi confirmada; comunique o responsável.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _disposing = true;
    _timer?.cancel();
    await _events?.cancel();
    await _action;
    await _refreshing;
    return super.close();
  }
}
