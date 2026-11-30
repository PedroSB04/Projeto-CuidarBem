import 'package:flutter_test/flutter_test.dart';
import 'package:cuidarbem/models/clinical_models.dart';
import 'package:cuidarbem/services/alarm_coordinator.dart';
import 'package:cuidarbem/services/notification_service.dart';

import 'dose_sync_test.dart' show MemoryStore;

class NativeTest extends NotificationService {
  bool enabled = true;
  final scheduled = <int, DateTime>{};
  final canceled = <int>[];
  @override
  Future<void> initialize() async {}
  @override
  Future<NotificationCapabilities> capabilities() async =>
      NotificationCapabilities(enabled, true);
  @override
  Future<void> schedule(
    int id,
    String token,
    DateTime at, {
    required bool exact,
    bool fullScreen = false,
  }) async {
    scheduled[id] = at;
  }

  @override
  Future<void> cancel(int id) async {
    canceled.add(id);
    scheduled.remove(id);
  }
}

void main() {
  test('reconciliacao idempotente mantem rota apos disparo e cancela tomada offline', () async {
    final local = MemoryStore(),
        native = NativeTest(),
        now = DateTime.now().toUtc();
    final coordinator = AlarmCoordinator(native);
    final snapshot = ClinicalSnapshot(
      medications: [],
      doses: [
        {
          'id': 'dose',
          'horario_previsto': now
              .add(const Duration(hours: 1))
              .toIso8601String(),
          'status': 'pendente',
        },
      ],
      receivedAt: now,
    );
    await coordinator.reconcile('elder', local, snapshot);
    final entries = await local.read('alarm_registry');
    final token = (entries!['dose'] as Map)['token'] as String;
    await coordinator.reconcile('elder', local, snapshot);
    expect(native.scheduled, hasLength(1));
    expect(native.canceled, isEmpty);
    final fired = ClinicalSnapshot(
      medications: [],
      doses: [
        {
          ...snapshot.doses.single,
          'horario_previsto': now
              .subtract(const Duration(seconds: 1))
              .toIso8601String(),
        },
      ],
      receivedAt: now,
    );
    await coordinator.reconcile('elder', local, fired);
    expect(await coordinator.resolve(local, token), 'dose');
    await local.enqueue(
      DoseOperation(
        actor: 'elder',
        id: 'op',
        data: {'elder': 'elder', 'doseId': 'dose', 'action': 'tomado'},
      ),
    );
    native.enabled = false;
    await coordinator.reconcile('elder', local, fired);
    expect(native.scheduled, isEmpty);
    expect(await coordinator.resolve(local, token), isNull);
  });
}
