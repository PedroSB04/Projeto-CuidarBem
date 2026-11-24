import 'package:cuidarbem_domain/cuidarbem_domain.dart';
import 'package:test/test.dart';

void main() {
  final scheduled = DateTime.utc(2026, 11, 24, 11); // 08h em São Paulo.
  DateTime after(int minutes) => scheduled.add(Duration(minutes: minutes));
  OverdueDecision evaluate(DoseOccurrence dose, int minutes, {int? version}) =>
      DosePolicy.evaluateOverdue(
        dose: dose,
        taskVersion: version ?? dose.version,
        now: after(minutes),
      );

  test('CT-07: não atrasa antes de 30 min; considera o limite inclusivo', () {
    final dose = DoseOccurrence(scheduledAt: scheduled);
    expect(evaluate(dose, 29), OverdueDecision.wait);
    expect(evaluate(dose, 30), OverdueDecision.markOverdue);
  });

  test('CT-06: primeiro adiamento de 15 min mantém tolerância original', () {
    final dose = DosePolicy.snooze(
      DoseOccurrence(scheduledAt: scheduled),
      scheduled,
    );
    expect(dose.snoozedUntil, after(15));
    expect(dose.overdueAt, after(30));
    expect(dose.version, 1);
    expect(evaluate(dose, 15), OverdueDecision.wait);
  });

  test(
    'CT-06: adiamento às 08h20 move alarme para 08h35 e limite para 08h50',
    () {
      final dose = DosePolicy.snooze(
        DoseOccurrence(scheduledAt: scheduled),
        after(20),
      );
      expect(dose.snoozedUntil, after(35));
      expect(dose.overdueAt, after(50));
      expect(evaluate(dose, 30), OverdueDecision.wait);
      expect(evaluate(dose, 49), OverdueDecision.wait);
      expect(evaluate(dose, 50), OverdueDecision.markOverdue);
    },
  );

  test('tarefas anteriores ao adiamento não alteram a dose', () {
    final dose = DosePolicy.snooze(
      DoseOccurrence(scheduledAt: scheduled),
      after(20),
    );
    expect(evaluate(dose, 60, version: 0), OverdueDecision.obsoleteTask);
  });

  test('terceiro adiamento é rejeitado, sem alterar o snapshot anterior', () {
    final first = DosePolicy.snooze(
      DoseOccurrence(scheduledAt: scheduled),
      scheduled,
    );
    final second = DosePolicy.snooze(first, after(15));
    expect(second.snoozeCount, 2);
    expect(second.overdueAt, after(45));
    expect(
      () => DosePolicy.snooze(second, after(30)),
      throwsA(
        isA<DoseActionException>().having(
          (e) => e.reason,
          'motivo',
          DoseActionError.snoozeLimit,
        ),
      ),
    );
    expect(second.snoozeCount, 2);
  });

  test('CT-05: confirmação repetida preserva a primeira data e versão', () {
    final taken = DosePolicy.confirm(
      DoseOccurrence(scheduledAt: scheduled),
      after(2),
    );
    expect(DosePolicy.confirm(taken, after(5)), same(taken));
    expect(taken.confirmedAt, after(2));
    expect(evaluate(taken, 40), OverdueDecision.noChange);
  });

  test('confirmação tardia é permitida e impede nova marcação de atraso', () {
    final taken = DosePolicy.confirm(
      DoseOccurrence(scheduledAt: scheduled, status: DoseStatus.atrasado),
      after(40),
    );
    expect(taken.status, DoseStatus.tomado);
    expect(evaluate(taken, 60), OverdueDecision.noChange);
  });

  for (final status in [DoseStatus.ignorado, DoseStatus.atrasado]) {
    test('estado ${status.name} não é reprocessado pela tarefa', () {
      expect(
        evaluate(DoseOccurrence(scheduledAt: scheduled, status: status), 60),
        OverdueDecision.noChange,
      );
    });
  }

  test('cancelamento evita alerta e confirmação', () {
    final dose = DoseOccurrence(scheduledAt: scheduled, cancelled: true);
    expect(evaluate(dose, 60), OverdueDecision.noChange);
    expect(
      () => DosePolicy.confirm(dose, after(2)),
      throwsA(isA<DoseActionException>()),
    );
  });

  test('adiamento após alerta preserva o estado atrasado', () {
    final dose = DosePolicy.snooze(
      DoseOccurrence(scheduledAt: scheduled, status: DoseStatus.atrasado),
      after(40),
    );
    expect(dose.status, DoseStatus.atrasado);
    expect(evaluate(dose, 80), OverdueDecision.noChange);
  });

  test('tomada e ignorada não podem ser adiadas', () {
    final taken = DosePolicy.confirm(
      DoseOccurrence(scheduledAt: scheduled),
      after(1),
    );
    expect(
      () => DosePolicy.snooze(taken, after(5)),
      throwsA(isA<DoseActionException>()),
    );
    expect(
      () => DosePolicy.snooze(
        DoseOccurrence(scheduledAt: scheduled, status: DoseStatus.ignorado),
        after(5),
      ),
      throwsA(isA<DoseActionException>()),
    );
  });

  test('não adia antes do horário e rejeita instantes sem UTC', () {
    final dose = DoseOccurrence(scheduledAt: scheduled);
    expect(
      () => DosePolicy.snooze(dose, after(-1)),
      throwsA(isA<DoseActionException>()),
    );
    expect(
      () => DoseOccurrence(scheduledAt: DateTime(2026, 11, 24)),
      throwsArgumentError,
    );
    expect(
      () => DosePolicy.confirm(dose, DateTime(2026, 11, 24)),
      throwsArgumentError,
    );
  });

  test('snapshots inconsistentes são rejeitados', () {
    expect(
      () => DoseOccurrence(scheduledAt: scheduled, snoozeCount: -1),
      throwsArgumentError,
    );
    expect(
      () => DoseOccurrence(scheduledAt: scheduled, snoozeCount: 3),
      throwsArgumentError,
    );
    expect(
      () => DoseOccurrence(scheduledAt: scheduled, version: -1),
      throwsArgumentError,
    );
    expect(
      () => DoseOccurrence(scheduledAt: scheduled, status: DoseStatus.adiado),
      throwsArgumentError,
    );
    expect(
      () => DoseOccurrence(scheduledAt: scheduled, status: DoseStatus.tomado),
      throwsArgumentError,
    );
    expect(
      () => DoseOccurrence(scheduledAt: scheduled, confirmedAt: scheduled),
      throwsArgumentError,
    );
    expect(
      () => DoseOccurrence(
        scheduledAt: scheduled,
        snoozeCount: 1,
        snoozedUntil: after(-1),
      ),
      throwsArgumentError,
    );
  });
}
