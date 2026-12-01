import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../application/dose_sync.dart';
import '../application/session_cubit.dart';
import '../models/clinical_models.dart';
import 'clinical_store.dart';
import 'alarm_coordinator.dart';
import 'fcm_service.dart';
import 'appointment_service.dart';
import 'appointment_alarm_coordinator.dart';
import '../models/consulta_model.dart';
import 'emergency_repository.dart';

class ClinicalService implements DoseTransport {
  ClinicalService(this.auth, this.db, this.functions);
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  late final appointments = AppointmentService(this);
  late final emergency = FirestoreEmergencyRepository(this);
  @override
  String? get currentActor =>
      auth.currentUser?.emailVerified == true ? auth.currentUser?.uid : null;
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      return (await functions
              .httpsCallable(
                name,
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 12),
                ),
              )
              .call<Map<String, dynamic>>({
                ...data,
                'originActor': data['originActor'] ?? currentActor,
              }))
          .data;
    } on FirebaseFunctionsException catch (error) {
      throw ClinicalFailure(error.code);
    }
  }

  @override
  Future<void> confirm(Map<String, dynamic> data) async {
    await call('confirmDose', data);
  }

  @override
  Future<void> stockMovement(Map<String, dynamic> data) async {
    await call('stockMovement', data);
  }

  Stream<void> changes(String elder) => Stream<void>.multi((sink) {
    void changed(QuerySnapshot<Map<String, dynamic>> value) {
      if (!value.metadata.isFromCache) sink.add(null);
    }

    final a = db
        .collection('idosos/$elder/medicamentos')
        .snapshots()
        .listen(changed, onError: sink.addError);
    final b = db
        .collection('idosos/$elder/registros_doses')
        .where(
          'horario_previsto',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 30)),
          ),
        )
        .snapshots()
        .listen(changed, onError: sink.addError);
    sink.onCancel = () async {
      await a.cancel();
      await b.cancel();
    };
  });
  Future<ClinicalSnapshot> fetch(String elder) async {
    try {
      final results = await Future.wait([
        db
            .collection('idosos/$elder/medicamentos')
            .get(const GetOptions(source: Source.server)),
        db
            .collection('idosos/$elder/registros_doses')
            .where(
              'horario_previsto',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                DateTime.now().subtract(const Duration(days: 30)),
              ),
            )
            .orderBy('horario_previsto')
            .get(const GetOptions(source: Source.server)),
      ]).timeout(const Duration(seconds: 12));
      Map<String, dynamic> jsonMap(Map<String, dynamic> data) => data.map(
        (key, value) => MapEntry(
          key,
          value is Timestamp ? value.toDate().toUtc().toIso8601String() : value,
        ),
      );
      return ClinicalSnapshot(
        medications: results[0].docs
            .map((d) => {...jsonMap(d.data()), 'id': d.id})
            .toList(),
        doses: results[1].docs
            .map((d) => {...jsonMap(d.data()), 'id': d.id})
            .toList(),
        receivedAt: DateTime.now().toUtc(),
      );
    } on FirebaseException catch (error) {
      throw ClinicalFailure(error.code);
    } on TimeoutException {
      throw const ClinicalFailure('deadline-exceeded');
    }
  }
}

/// Uma base por conta; o UID autenticado é revalidado em cada uso e envio.
class ClinicalSession with WidgetsBindingObserver {
  ClinicalSession(
    this.service, {
    this.alarms,
    this.onAlarm,
    this.onAgenda,
    bool enablePush = false,
  }) {
    push = enablePush && alarms != null
        ? FcmService(service, alarms!.native)
        : null;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => synchronize());
    if (alarms != null) {
      _alarmTick = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _presentDue(),
      );
    }
    _authChanges = service.auth.authStateChanges().listen((_) => synchronize());
  }
  final ClinicalService service;
  late final FcmService? push;
  final AlarmCoordinator? alarms;
  final Future<void> Function(ClinicalSession session, String dose)? onAlarm;
  final Future<void> Function(
    ClinicalSession session,
    String elder,
    String appointment,
  )?
  onAgenda;
  late final AppointmentAlarmCoordinator? appointmentAlarms = alarms == null
      ? null
      : AppointmentAlarmCoordinator(alarms!.native);
  String? _alarmActor;
  final Set<String> _shown = {};
  String? visibleAlarm;
  Timer? _alarmTick;
  bool _checking = false;
  Future<void> updateAlarms() async {
    final actor = service.currentActor;
    if (alarms == null || actor == null) return;
    final local = await store(actor);
    final profile = await local.read('profile');
    if (profile?['tipo_perfil'] != 'Idoso') return;
    final cache = await local.read('elder:$actor');
    alarms!.native.onOpen = (token) {
      unawaited(openAlarmToken(token));
    };
    if (cache != null) {
      await alarms!.reconcile(actor, local, ClinicalSnapshot.fromMap(cache));
    }
    final agenda = await local.read('appointments:$actor');
    if (agenda != null) {
      await appointmentAlarms?.reconcile(
        local,
        (agenda['items'] as List)
            .map((a) => ConsultaModel(Map<String, dynamic>.from(a as Map)))
            .toList(),
      );
    }
    final launch = alarms!.native.launchToken;
    if (launch != null) {
      alarms!.native.launchToken = null;
      unawaited(openAlarmToken(launch));
    }
    await _presentDue();
  }

  Future<void> _presentDue() async {
    final actor = service.currentActor;
    if (_checking ||
        _disposed ||
        _loggingOut ||
        actor == null ||
        visibleAlarm != null ||
        onAlarm == null ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _checking = true;
    try {
      final local = await store(actor);
      final entries = await local.read('alarm_registry') ?? {};
      if (_disposed || _loggingOut || service.currentActor != actor) return;
      for (final entry in entries.entries) {
        final value = entry.value as Map;
        final stamp = value['stamp'] as String?;
        if (stamp == null) continue;
        final instant = DateTime.tryParse(value['when'] as String? ?? '');
        if (instant != null &&
            !instant.isAfter(DateTime.now()) &&
            DateTime.now().difference(instant).inMinutes < 2 &&
            _shown.add('${entry.key}:$stamp')) {
          unawaited(onAlarm?.call(this, entry.key));
          break;
        }
      }
    } catch (_) {
      /* Preservar a fila persistente. */
    } finally {
      _checking = false;
    }
  }

  Future<void> openAlarmToken(String token) async {
    final actor = service.currentActor;
    if (actor == null || alarms == null) return;
    final local = await store(actor);
    final id = await alarms!.resolve(local, token);
    if (id != null) {
      await onAlarm?.call(this, id);
    } else {
      final appointment = await appointmentAlarms?.resolve(local, token);
      if (appointment != null) await onAgenda?.call(this, actor, appointment);
    }
  }

  Timer? _timer;
  StreamSubscription<User?>? _authChanges;
  Future<void>? _sending;
  final Set<Future<void>> _closing = {};
  bool _loggingOut = false, _disposed = false;
  final Map<String, Future<EncryptedClinicalStore>> _stores = {};
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_resume());
  }

  Future<void> _resume() async {
    try {
      await _sending;
      final actor = service.currentActor;
      if (actor != null && alarms != null) {
        final local = await store(actor);
        final entries = await local.read('alarm_registry');
        if (entries != null) {
          for (final value in entries.values) {
            final date = DateTime.tryParse(
              (value as Map)['when'] as String? ?? '',
            );
            if (date != null && date.isAfter(DateTime.now())) {
              value.remove('stamp');
            }
          }
          await local.write('alarm_registry', entries);
        }
        await appointmentAlarms?.invalidateFuture(local);
      }
      await synchronize();
    } catch (_) {
      /* Dados e fila preservados; a interface informa o estado. */
    }
  }

  void draining(Future<void> close) {
    _closing.add(close);
    unawaited(
      close.then(
        (_) {
          _closing.remove(close);
        },
        onError: (Object error, StackTrace stack) {
          _closing.remove(close);
        },
      ),
    );
  }

  Future<void> synchronize() =>
      _sending ??= _synchronize().whenComplete(() => _sending = null);
  Future<void> _synchronize() async {
    final actor = service.currentActor;
    if (_loggingOut || _disposed) return;
    try {
      if (alarms != null && _alarmActor != actor) {
        await alarms!.native.initialize();
        await alarms!.native.cancelAll();
        _alarmActor = actor;
        if (actor != null) {
          final local = await store(actor);
          for (final registry in ['alarm_registry', 'appointment_alarms']) {
            final entries = await local.read(registry);
            if (entries != null) {
              for (final value in entries.values) {
                (value as Map).remove('stamp');
              }
              await local.write(registry, entries);
            }
          }
        }
      }
      if (actor == null) return;
      await updateAlarms();
      await DoseSync(actor, await store(actor), service).sync();
      final local = await store(actor);
      if (alarms != null &&
          (await local.read('profile'))?['tipo_perfil'] == 'Idoso') {
        try {
          final snapshot = await service.fetch(actor);
          await local.write('elder:$actor', snapshot.toMap());
        } on ClinicalFailure catch (e) {
          if (e.code == 'permission-denied') {
            await local.remove('elder:$actor');
            await alarms?.native.cancelAll();
          }
        }
      }
      if ((await local.read('profile'))?['tipo_perfil'] == 'Idoso') {
        try {
          final agenda = await service.appointments.fetch(actor);
          if (_disposed || _loggingOut || service.currentActor != actor) return;
          await local.write('appointments:$actor', {
            'items': agenda.map((a) => a.data).toList(),
            'receivedAt': DateTime.now().toUtc().toIso8601String(),
          });
        } on ClinicalFailure catch (e) {
          if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
            await local.remove('appointments:$actor');
            await appointmentAlarms?.reconcile(local, []);
          }
        }
      }
      await updateAlarms();
    } catch (_) {
      /* A fila permanece no armazenamento seguro. */
    }
  }

  Future<EncryptedClinicalStore> store(String actor) {
    if (service.currentActor != actor) {
      throw const SafeFailure('Entre novamente na conta de origem.');
    }
    return _stores.putIfAbsent(
      actor,
      () => EncryptedClinicalStore.open(actor).catchError((Object error) {
        _stores.remove(actor);
        throw error;
      }),
    );
  }

  Future<void> beforeLogout(String actor) async {
    _loggingOut = true;
    try {
      await _sending;
      await Future.wait(_closing.toList());
      final local = await store(actor);
      final operations = await local.operations();
      if (operations.any(
        (o) =>
            o.status == OperationStatus.pending ||
            o.status == OperationStatus.rejected,
      )) {
        throw const SafeFailure(
          'Há ações pendentes ou rejeitadas. Abra Tratamentos e doses para sincronizar ou revisar antes de sair.',
        );
      }
      await push?.disableForLogout(actor);
      await alarms?.native.cancelAll();
      await local.database.delete('cache');
      await local.close();
      _stores.remove(actor);
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    _alarmTick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    await _authChanges?.cancel();
    await _sending;
    await push?.close();
    await Future.wait(_closing.toList());
    for (final future in _stores.values) {
      try {
        await (await future).close();
      } catch (_) {
        /* Não remover dados nem chaves. */
      }
    }
    _stores.clear();
  }
}
