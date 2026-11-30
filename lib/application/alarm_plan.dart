import '../models/clinical_models.dart';

class AlarmItem {
  const AlarmItem(this.dose, this.when);
  final String dose;
  final DateTime when;
}

bool mayReadDoseInstructions(
  Map<String, dynamic> dose,
  List<DoseOperation> operations,
) =>
    dose['cancelado'] != true &&
    !['tomado', 'ignorado'].contains(dose['status']) &&
    !operations.any(
      (o) =>
          o.dose == dose['id'] &&
          ['tomado', 'ignorado'].contains(o.data['action']),
    );

List<AlarmItem> alarmPlan(
  ClinicalSnapshot snapshot,
  List<DoseOperation> operations,
  DateTime now,
) {
  final result = <AlarmItem>[];
  for (final dose in snapshot.doses) {
    if (dose['cancelado'] == true ||
        ['tomado', 'ignorado'].contains(dose['status'])) {
      continue;
    }
    final actions = operations.where(
      (o) =>
          o.dose == dose['id'] &&
          ![
            OperationStatus.rejected,
            OperationStatus.reviewed,
          ].contains(o.status),
    );
    if (actions.any((o) => ['tomado', 'ignorado'].contains(o.data['action']))) {
      continue;
    }
    var at = DateTime.parse(
      (dose['adiado_ate'] ?? dose['horario_previsto']) as String,
    ).toUtc();
    var count = dose['numero_adiamentos'] as int? ?? 0;
    for (final op in actions.where((o) => o.data['action'] == 'adiado')) {
      final number = op.data['snoozeNumber'] as int;
      if (number > count) {
        count = number;
        at = DateTime.parse(op.data['declaredAt'] as String)
            .add(const Duration(minutes: 15));
      }
    }
    if (at.isAfter(now)) result.add(AlarmItem(dose['id'] as String, at));
  }
  result.sort((a, b) => a.when.compareTo(b.when));
  return result;
}

int nextSnooze(
  Map<String, dynamic> dose,
  List<DoseOperation> operations,
  DateTime now,
) {
  if (dose['cancelado'] == true ||
      ['tomado', 'ignorado'].contains(dose['status']) ||
      now.isBefore(DateTime.parse(dose['horario_previsto'] as String))) {
    throw const FormatException('Esta dose não pode ser adiada.');
  }
  var count = dose['numero_adiamentos'] as int? ?? 0;
  for (final op in operations.where(
    (o) =>
        o.dose == dose['id'] &&
        ![
          OperationStatus.rejected,
          OperationStatus.reviewed,
        ].contains(o.status),
  )) {
    if (['tomado', 'ignorado'].contains(op.data['action'])) {
      throw const FormatException('Dose já registrada neste aparelho.');
    }
    if (op.data['action'] == 'adiado' &&
        (op.data['snoozeNumber'] as int) > count) {
      count = op.data['snoozeNumber'] as int;
    }
  }
  if (count >= 2) {
    throw const FormatException('Esta dose já foi adiada duas vezes.');
  }
  return count + 1;
}
