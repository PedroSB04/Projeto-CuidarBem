import 'dart:io';
import 'dart:math';

import '../application/alarm_plan.dart';
import '../models/clinical_models.dart';
import 'clinical_store.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

class AlarmCoordinator {
  AlarmCoordinator(this.native);
  final NotificationService native;
  String status = 'Lembretes ainda não preparados.';
  DateTime? horizon;
  Future<void>? _working;
  Future<void> reconcile(
    String actor,
    ClinicalStore local,
    ClinicalSnapshot snapshot,
  ) async {
    final previous = _working;
    final next = () async {
      try {
        await previous;
      } catch (_) {}
      await _reconcile(actor, local, snapshot);
    }();
    _working = next;
    try {
      await next;
    } catch (_) {
      status = 'Não foi possível concluir a preparação dos lembretes. Confira as permissões e tente novamente.';
      horizon = null;
      rethrow;
    } finally {
      if (identical(_working, next)) _working = null;
    }
  }

  Future<void> _reconcile(
    String actor,
    ClinicalStore local,
    ClinicalSnapshot snapshot,
  ) async {
    status = 'Preparando lembretes…';
    horizon = null;
    await native.initialize();
    final caps = await native.capabilities();
    final fullScreen =
        caps.fullScreen &&
        (await local.read('alarm_settings'))?['full_screen'] == true;
    final registry = await local.read('alarm_registry') ?? <String, dynamic>{};
    final entries = Map<String, dynamic>.from(registry);
    final plan = alarmPlan(
      snapshot,
      await local.operations(),
      DateTime.now().toUtc(),
    ).take(Platform.isIOS ? 60 : 400).toList();
    final operations = await local.operations();
    final keep = snapshot.doses
        .where(
          (d) =>
              d['cancelado'] != true &&
              !['tomado', 'ignorado'].contains(d['status']) &&
              !operations.any(
                (o) =>
                    o.dose == d['id'] &&
                    ['tomado', 'ignorado'].contains(o.data['action']) &&
                    ![
                      OperationStatus.rejected,
                      OperationStatus.reviewed,
                    ].contains(o.status),
              ),
        )
        .map((d) => d['id'] as String)
        .toSet();
    // Cancelar doses resolvidas antes de qualquer novo agendamento que possa falhar.
    for (final key in entries.keys.toList()) {
      if (!keep.contains(key)) {
        await native.cancel((entries[key] as Map)['id'] as int);
        entries.remove(key);
      }
    }
    await local.write('alarm_registry', entries);
    if (!caps.enabled) {
      status = 'Notificações desativadas. Abra as permissões para ativar os lembretes.';
      return;
    }
    for (final item in plan) {
      final key = item.dose;
      keep.add(key);
      final old = entries[key] as Map?;
      final entry = old == null
          ? <String, dynamic>{
              'token': operationId(),
              'id': Random.secure().nextInt(2147483646) + 1,
            }
          : Map<String, dynamic>.from(old);
      if (old == null) {
        while (entries.values.any((v) => (v as Map)['id'] == entry['id'])) {
          entry['id'] = Random.secure().nextInt(2147483646) + 1;
        }
      }
      entries[key] = entry;
      final stamp = '${item.when.toIso8601String()}:${caps.exact}:$fullScreen';
      entry['when'] = item.when.toIso8601String();
      if (caps.enabled && entry['stamp'] != stamp) {
        await local.write(
          'alarm_registry',
          entries,
        ); // rota durável antes do efeito externo
        if (entry['stamp'] != null) await native.cancel(entry['id'] as int);
        await native.schedule(
          entry['id'] as int,
          entry['token'] as String,
          item.when,
          exact: caps.exact,
          fullScreen: fullScreen,
        );
        entry['stamp'] = stamp;
        await local.write('alarm_registry', entries);
      }
    }
    for (final key in entries.keys.toList()) {
      if (!keep.contains(key)) {
        await native.cancel((entries[key] as Map)['id'] as int);
        entries.remove(key);
      }
    }
    await local.write('alarm_registry', entries);
    horizon = plan.isEmpty ? null : plan.last.when;
    if (!caps.enabled) {
      horizon = null;
      status = 'Notificações desativadas. Abra as permissões para ativar os lembretes.';
      return;
    }
    status =
        '${plan.length} lembretes preparados. ${caps.exact ? 'Precisão autorizada no Android.' : 'Entrega aproximada/padrão do sistema.'}';
  }

  Future<String?> resolve(ClinicalStore local, String token) async {
    final entries = await local.read('alarm_registry') ?? {};
    for (final entry in entries.entries) {
      if ((entry.value as Map)['token'] == token) return entry.key;
    }
    return null;
  }
}
