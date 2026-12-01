import 'dart:io';
import 'dart:math';

import '../application/appointment_plan.dart';
import '../models/consulta_model.dart';
import 'clinical_store.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

class AppointmentAlarmCoordinator {
  AppointmentAlarmCoordinator(this.native, {DateTime Function()? now})
    : clock = now ?? DateTime.now;
  final NotificationService native;
  final DateTime Function() clock;
  Future<void>? _working;
  String status = 'Abra a agenda para preparar os lembretes.';
  Future<void> invalidateFuture(ClinicalStore local) async {
    await _working;
    final entries = await local.read('appointment_alarms');
    if (entries == null) return;
    for (final entry in entries.values) {
      final value = entry as Map;
      final at = DateTime.tryParse(value['when'] as String? ?? '');
      if (at != null && at.isAfter(clock().toUtc())) value.remove('stamp');
    }
    await local.write('appointment_alarms', entries);
  }

  Future<void> reconcile(
    ClinicalStore local,
    List<ConsultaModel> appointments,
  ) async {
    final previous = _working;
    final next = () async {
      try {
        await previous;
      } catch (_) {}
      try {
        await _reconcile(local, appointments);
      } catch (_) {
        status = 'Não foi possível atualizar os lembretes da agenda. Abra a agenda e tente novamente.';
        rethrow;
      }
    }();
    _working = next;
    try {
      await next;
    } finally {
      if (identical(_working, next)) _working = null;
    }
  }

  Future<void> _reconcile(
    ClinicalStore local,
    List<ConsultaModel> appointments,
  ) async {
    await native.initialize();
    final caps = await native.capabilities();
    final now = clock().toUtc();
    final plan = appointmentPlan(
      appointments,
      now,
    ).take(Platform.isIOS ? 12 : 80).toList();
    final entries = Map<String, dynamic>.from(
      await local.read('appointment_alarms') ?? {},
    );
    final keep = plan.map((p) => p.key).toSet();
    // Uma notificacao ja entregue continua abrindo a agenda ate o compromisso.
    for (final entry in entries.entries) {
      final value = entry.value as Map;
      final when = DateTime.tryParse(value['when'] as String? ?? '');
      if (when != null &&
          !when.isAfter(now) &&
          appointments.any(
            (a) =>
                !a.canceled &&
                a.at.isAfter(now) &&
                entry.key.startsWith('${a.id}:${a.version}:'),
          )) {
        keep.add(entry.key);
      }
    }
    // Remover notificacoes antigas mesmo se novas permissoes/agendamentos falharem.
    for (final key in entries.keys.toList()) {
      if (!keep.contains(key) || !caps.enabled) {
        await native.cancel((entries[key] as Map)['id'] as int);
        entries.remove(key);
        await local.write('appointment_alarms', entries);
      }
    }
    if (!caps.enabled) {
      status = 'Notificações desativadas. Ative os lembretes na agenda.';
      return;
    }
    for (final reminder in plan) {
      final entry = Map<String, dynamic>.from(
        entries[reminder.key] as Map? ??
            {
              'token': operationId(),
              'id': -100000 - Random.secure().nextInt(2000000000),
              'appointment': reminder.appointment,
            },
      );
      if (!entries.containsKey(reminder.key)) {
        while (entries.values.any((v) => (v as Map)['id'] == entry['id'])) {
          entry['id'] = -100000 - Random.secure().nextInt(2000000000);
        }
      }
      final stamp = '${reminder.when.toIso8601String()}:${caps.exact}';
      entry['when'] = reminder.when.toIso8601String();
      entries[reminder.key] = entry;
      if (entry['stamp'] != stamp) {
        await local.write('appointment_alarms', entries);
        await native.scheduleAppointment(
          entry['id'] as int,
          entry['token'] as String,
          reminder.when,
          exact: caps.exact,
        );
        entry['stamp'] = stamp;
        await local.write('appointment_alarms', entries);
      }
    }
    status =
        '${plan.length} avisos futuros preparados neste celular. ${caps.exact ? 'Precisão autorizada.' : 'Horários sujeitos à entrega aproximada do sistema.'} Abra o app para receber alterações.';
  }

  Future<String?> resolve(ClinicalStore local, String token) async {
    final entries = await local.read('appointment_alarms') ?? {};
    for (final value in entries.values) {
      final entry = value as Map;
      if (entry['token'] == token) return entry['appointment'] as String;
    }
    return null;
  }
}
