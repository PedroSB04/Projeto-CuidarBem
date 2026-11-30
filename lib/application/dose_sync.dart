import '../models/clinical_models.dart';
import '../services/clinical_store.dart';

class ClinicalFailure implements Exception {
  const ClinicalFailure(this.code);
  final String code;
}

abstract class DoseTransport {
  String? get currentActor;
  Future<void> confirm(Map<String, dynamic> data);
  Future<void> stockMovement(Map<String, dynamic> data);
}

class DoseSync {
  DoseSync(this.actor, this.local, this.transport);
  final String actor;
  final ClinicalStore local;
  final DoseTransport transport;
  Future<void>? _running;
  Future<void> sync() =>
      _running ??= _send().whenComplete(() => _running = null);
  Future<void> _send() async {
    for (final operation in await local.operations()) {
      if (transport.currentActor != actor) return;
      if (operation.actor != actor ||
          operation.status != OperationStatus.pending) {
        continue;
      }
      try {
        if (operation.isStock) {
          await transport.stockMovement({
            ...operation.data,
            'originActor': operation.actor,
          });
        } else {
          await transport.confirm({
            ...operation.data,
            'originActor': operation.actor,
          });
        }
        await local.mark(operation.id, OperationStatus.processed);
      } on ClinicalFailure catch (error) {
        if ([
          'permission-denied',
          'failed-precondition',
          'invalid-argument',
        ].contains(error.code)) {
          await local.mark(operation.id, OperationStatus.rejected);
          if (error.code == 'permission-denied') {
            await local.remove('elder:${operation.elder}');
          }
        } else {
          return;
        } // Timeout/transporte/limites: preservar e repetir com mesmo opId.
      } catch (_) {
        return;
      }
    }
  }
}
