import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:cuidarbem/application/appointment_plan.dart';
import 'package:cuidarbem/application/appointment_cubit.dart';
import 'package:cuidarbem/application/dose_sync.dart';
import 'package:cuidarbem/models/consulta_model.dart';
import 'package:cuidarbem/services/appointment_service.dart';
import 'package:cuidarbem/services/appointment_alarm_coordinator.dart';
import 'package:cuidarbem/services/notification_service.dart';

import 'dose_sync_test.dart' show MemoryStore;

ConsultaModel appointment({
  DateTime? at,
  int version = 1,
  bool canceled = false,
  bool fasting = false,
}) {
  final time = at ?? DateTime.utc(2026, 12, 4, 13);
  return ConsultaModel({
    'id_consulta': 'agenda-test',
    'versao': version,
    'tipo': 'exame',
    'descricao': 'Exame fictício',
    'local': 'Local fictício',
    'especialidade': '',
    'data_hora': time.toIso8601String(),
    'horario_local': civilTime(appointmentWall(time, 'America/Sao_Paulo')),
    'fuso': 'America/Sao_Paulo',
    'cancelada': canceled,
    'requer_jejum': fasting,
    'instrucoes_jejum': fasting ? 'Orientação recebida' : '',
    'inicio_jejum': fasting
        ? time.subtract(const Duration(hours: 8)).toIso8601String()
        : null,
    'avisos_jejum': fasting
        ? [
            time.subtract(const Duration(hours: 14)).toIso8601String(),
            time.subtract(const Duration(hours: 4)).toIso8601String(),
          ]
        : [],
  });
}

class AgendaRepositoryFake implements AppointmentRepository {
  @override
  String? currentActor = 'care';
  List<ConsultaModel> items = [];
  String? failure;
  Completer<void>? gate;
  final saved = <Map<String, dynamic>>[], canceled = <Map<String, dynamic>>[];
  @override
  Stream<void> get identityChanges => const Stream.empty();
  @override
  Stream<void> changes(String elder) => const Stream.empty();
  @override
  Future<List<ConsultaModel>> fetch(String elder) async {
    if (failure != null) throw ClinicalFailure(failure!);
    return items;
  }

  @override
  Future<void> save(Map<String, dynamic> request) async {
    saved.add(request);
    if (gate != null) await gate!.future;
    if (failure != null) throw ClinicalFailure(failure!);
  }

  @override
  Future<void> cancel(Map<String, dynamic> request) async {
    canceled.add(request);
  }
}

class AgendaNativeFake extends NotificationService {
  bool enabled = true, fail = false;
  int calls = 0;
  final scheduled = <int, DateTime>{};
  final canceled = <int>[];
  @override
  Future<void> initialize() async {}
  @override
  Future<NotificationCapabilities> capabilities() async =>
      NotificationCapabilities(enabled, true);
  @override
  Future<void> scheduleAppointment(
    int id,
    String token,
    DateTime at, {
    required bool exact,
  }) async {
    calls++;
    if (fail) throw StateError('failure');
    scheduled[id] = at;
  }

  @override
  Future<void> cancel(int id) async {
    canceled.add(id);
    scheduled.remove(id);
  }
}

void main() {
  test('retorno ao app restaura avisos futuros retirados pelo sistema sem trocar token', () async {
    final now = DateTime.utc(2026, 12, 1, 12);
    final local = MemoryStore(), native = AgendaNativeFake();
    final alarms = AppointmentAlarmCoordinator(native, now: () => now);
    final a = appointment(at: now.add(const Duration(hours: 3)));
    await alarms.reconcile(local, [a]);
    final token =
        ((await local.read('appointment_alarms'))!.values.single
            as Map)['token'];
    native.scheduled.clear();
    await alarms.invalidateFuture(local);
    await alarms.reconcile(local, [a]);
    expect(native.scheduled, hasLength(1));
    expect(
      ((await local.read('appointment_alarms'))!.values.single as Map)['token'],
      token,
    );
  });
  test(
    'rota de notificação entregue permanece até compromisso e some ao cancelar',
    () async {
      var now = DateTime.utc(2026, 12, 1, 12);
      final local = MemoryStore(), native = AgendaNativeFake();
      final alarms = AppointmentAlarmCoordinator(native, now: () => now);
      final a = appointment(at: now.add(const Duration(hours: 3)));
      await alarms.reconcile(local, [a]);
      final token =
          ((await local.read('appointment_alarms'))!.values.single
                  as Map)['token']
              as String;
      now = now.add(const Duration(hours: 1, seconds: 1));
      await alarms.reconcile(local, [a]);
      expect(await alarms.resolve(local, token), a.id);
      expect(native.calls, 1);
      await alarms.reconcile(local, [
        ConsultaModel({...a.data, 'cancelada': true}),
      ]);
      expect(await alarms.resolve(local, token), isNull);
    },
  );
  test(
    'CT-09: plano 24h/2h não produz avisos retroativos nem de cancelados',
    () {
      final a = appointment();
      final all = appointmentPlan([a], a.at.subtract(const Duration(days: 2)));
      expect(all.map((r) => r.kind), ['24h', '2h']);
      expect(
        appointmentPlan([
          a,
        ], a.at.subtract(const Duration(hours: 3))).single.kind,
        '2h',
      );
      expect(
        appointmentPlan([a], a.at.subtract(const Duration(hours: 2))),
        isEmpty,
      );
      expect(appointmentPlan([a], a.at), isEmpty);
      expect(
        appointmentPlan([
          appointment(canceled: true),
        ], a.at.subtract(const Duration(days: 2))),
        isEmpty,
      );
    },
  );
  test(
    'CT-10: jejum explícito inclui início/noite/manhã, nunca após exame',
    () {
      final a = appointment(fasting: true);
      final plan = appointmentPlan([a], a.at.subtract(const Duration(days: 2)));
      expect(plan, hasLength(5));
      expect(plan.every((r) => r.when.isBefore(a.at)), isTrue);
      final forged = ConsultaModel({
        ...a.data,
        'avisos_jejum': [a.at.add(const Duration(hours: 1)).toIso8601String()],
      });
      expect(appointmentPlan([forged], a.at).length, 0);
      expect(
        appointmentPlan(
          [forged],
          a.at.subtract(const Duration(days: 2)),
        ).every((r) => r.when.isBefore(a.at)),
        isTrue,
      );
    },
  );
  test(
    'conversão IANA usa região e rejeita horário inexistente em transição DST',
    () {
      expect(
        appointmentInstant(DateTime(2026, 12, 4, 10), 'America/Sao_Paulo'),
        DateTime.utc(2026, 12, 4, 13),
      );
      expect(
        () =>
            appointmentInstant(DateTime(2026, 3, 8, 2, 30), 'America/New_York'),
        throwsFormatException,
      );
      expect(
        () => appointmentInstant(DateTime(2026, 12, 4), 'invalido'),
        throwsFormatException,
      );
    },
  );
  test('reconciliação cancela versões antigas antes de agendar novas; retry restaura falha', () async {
    final native = AgendaNativeFake(),
        local = MemoryStore(),
        coordinator = AppointmentAlarmCoordinator(AgendaNativeFake());
    final alarms = AppointmentAlarmCoordinator(native);
    final a = appointment(
      at: DateTime.now().toUtc().add(const Duration(days: 3)),
    );
    await alarms.reconcile(local, [a]);
    final original = Map<int, DateTime>.from(native.scheduled);
    final route =
        ((await local.read('appointment_alarms'))!.values.first as Map)['token']
            as String;
    expect(await alarms.resolve(local, route), a.id);
    await alarms.reconcile(local, [a]);
    expect(native.calls, 2);
    native.fail = true;
    await expectLater(
      alarms.reconcile(local, [appointment(at: a.at, version: 2)]),
      throwsStateError,
    );
    expect(original.keys.every(native.canceled.contains), isTrue);
    expect(native.scheduled, isEmpty);
    native.fail = false;
    await alarms.reconcile(local, [appointment(at: a.at, version: 2)]);
    expect(native.scheduled, hasLength(2));
    expect(native.scheduled.keys.every((i) => i < -100000), isTrue);
    native.enabled = false;
    await alarms.reconcile(local, [a]);
    expect(native.scheduled, isEmpty);
    await coordinator.reconcile(MemoryStore(), []);
  });
  test(
    'cache offline preservado; revogação remove agenda e cancela lembretes',
    () async {
      final repo = AgendaRepositoryFake()..currentActor = 'elder';
      final local = MemoryStore(), native = AgendaNativeFake();
      repo.items = [
        appointment(at: DateTime.now().toUtc().add(const Duration(days: 3))),
      ];
      final cubit = AppointmentCubit(
        'elder',
        'elder',
        local,
        repo,
        alarms: AppointmentAlarmCoordinator(native),
      );
      await cubit.start();
      expect(cubit.state.online, isTrue);
      expect(native.scheduled, hasLength(2));
      repo.failure = 'unavailable';
      await cubit.refresh();
      expect(cubit.state.online, isFalse);
      expect(cubit.state.items, hasLength(1));
      repo.failure = 'permission-denied';
      await cubit.refresh();
      expect(cubit.state.items, isEmpty);
      expect(await local.read('appointments:elder'), isNull);
      expect(native.scheduled, isEmpty);
      await cubit.close();
    },
  );
}
