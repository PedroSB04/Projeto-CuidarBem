import 'package:flutter_test/flutter_test.dart';
import 'package:cuidarbem/application/alarm_plan.dart';
import 'package:cuidarbem/models/clinical_models.dart';

void main() {
  test('voz nao repete instrucoes de dose finalizada ou com acao local mesmo rejeitada', () {
    final d = <String, dynamic>{'id': 'dose', 'status': 'pendente'};
    expect(mayReadDoseInstructions(d, []), isTrue);
    expect(mayReadDoseInstructions({...d, 'status': 'tomado'}, []), isFalse);
    final op = DoseOperation(
      actor: 'elder',
      id: 'op',
      data: {'elder': 'elder', 'doseId': 'dose', 'action': 'tomado'},
      status: OperationStatus.rejected,
    );
    expect(mayReadDoseInstructions(d, [op]), isFalse);
  });
  final now = DateTime.utc(2026, 11, 30, 8, 20);
  Map<String, dynamic> dose() => {
    'id': 'dose',
    'status': 'pendente',
    'horario_previsto': '2026-11-30T08:00:00Z',
    'cancelado': false,
  };
  ClinicalSnapshot snapshot(Map<String, dynamic> d) =>
      ClinicalSnapshot(medications: [], doses: [d], receivedAt: now);
  DoseOperation snooze(
    int n, {
    OperationStatus status = OperationStatus.pending,
  }) => DoseOperation(
    actor: 'elder',
    id: 'op$n',
    data: {
      'elder': 'elder',
      'doseId': 'dose',
      'action': 'adiado',
      'snoozeNumber': n,
      'declaredAt': now.toIso8601String(),
    },
    status: status,
  );
  test('adiamento offline usa instante da acao mais 15; limite nao reinicia ao reabrir', () {
    final ops = [snooze(1)];
    expect(
      alarmPlan(snapshot(dose()), ops, now).single.when,
      now.add(const Duration(minutes: 15)),
    );
    expect(nextSnooze(dose(), ops, now), 2);
    expect(
      () => nextSnooze(dose(), [
        ...ops,
        snooze(2, status: OperationStatus.processed),
      ], now),
      throwsFormatException,
    );
  });
  test('tomada pendente suprime alarme; rejeicao permite reconciliacao', () {
    final d = {
      ...dose(),
      'horario_previsto': now.add(const Duration(hours: 1)).toIso8601String(),
    };
    final op = DoseOperation(
      actor: 'elder',
      id: 'op',
      data: {'elder': 'elder', 'doseId': 'dose', 'action': 'tomado'},
    );
    expect(alarmPlan(snapshot(d), [op], now), isEmpty);
    expect(
      alarmPlan(snapshot(d), [op.withStatus(OperationStatus.rejected)], now),
      hasLength(1),
    );
  });
  test('canceladas e terminais nao agendam; nao se adia antes da hora', () {
    for (final status in ['tomado', 'ignorado']) {
      expect(
        alarmPlan(snapshot({...dose(), 'status': status}), [snooze(1)], now),
        isEmpty,
      );
    }
    expect(
      alarmPlan(snapshot({...dose(), 'cancelado': true}), [snooze(1)], now),
      isEmpty,
    );
    expect(
      () => nextSnooze(dose(), [], now.subtract(const Duration(hours: 1))),
      throwsFormatException,
    );
  });
}
