/// Estados persistidos definidos pela especificação original.
enum DoseStatus { pendente, tomado, adiado, ignorado, atrasado }

enum OverdueDecision { obsoleteTask, noChange, wait, markOverdue }

enum DoseActionError {
  cancelled,
  alreadyIgnored,
  alreadyTaken,
  tooEarly,
  snoozeLimit,
}

final class DoseActionException implements Exception {
  const DoseActionException(this.reason);
  final DoseActionError reason;

  @override
  String toString() => 'DoseActionException(${reason.name})';
}

/// Snapshot de uma ocorrência. Não representa confirmação local não sincronizada.
/// Instantes são UTC; os horários recorrentes/fusos ficam no plano de tratamento.
final class DoseOccurrence {
  DoseOccurrence({
    required this.scheduledAt,
    this.status = DoseStatus.pendente,
    this.snoozeCount = 0,
    this.snoozedUntil,
    this.confirmedAt,
    this.version = 0,
    this.cancelled = false,
  }) {
    _requireUtc(scheduledAt, 'scheduledAt');
    if (snoozedUntil != null) _requireUtc(snoozedUntil!, 'snoozedUntil');
    if (confirmedAt != null) _requireUtc(confirmedAt!, 'confirmedAt');
    if (snoozeCount < 0 || snoozeCount > DosePolicy.maximumSnoozes) {
      throw ArgumentError.value(snoozeCount, 'snoozeCount');
    }
    if (version < 0) throw ArgumentError.value(version, 'version');
    if ((snoozeCount > 0) != (snoozedUntil != null)) {
      throw ArgumentError(
        'Adiamentos exigem contagem e instante correspondentes.',
      );
    }
    if (status == DoseStatus.adiado && snoozedUntil == null) {
      throw ArgumentError('Dose adiada exige snoozedUntil.');
    }
    if ((status == DoseStatus.tomado) != (confirmedAt != null)) {
      throw ArgumentError('Somente dose tomada possui confirmedAt.');
    }
    if (snoozedUntil != null && snoozedUntil!.isBefore(scheduledAt)) {
      throw ArgumentError('Adiamento não pode anteceder a dose.');
    }
  }

  final DateTime scheduledAt;
  final DoseStatus status;
  final int snoozeCount;
  final DateTime? snoozedUntil;
  final DateTime? confirmedAt;
  final int version;
  final bool cancelled;

  DateTime get overdueAt {
    final original = scheduledAt.add(DosePolicy.overdueTolerance);
    final postponed = snoozedUntil?.add(DosePolicy.snoozeGrace);
    return postponed != null && postponed.isAfter(original)
        ? postponed
        : original;
  }
}

/// Política pura. Autorização, transação, deduplicação de operações e auditoria
/// continuam obrigatórias no servidor; este código não substitui essas camadas.
abstract final class DosePolicy {
  static const overdueTolerance = Duration(minutes: 30);
  static const snoozeDuration = Duration(minutes: 15);
  static const snoozeGrace = Duration(minutes: 15);
  static const maximumSnoozes = 2;

  static DoseOccurrence snooze(DoseOccurrence dose, DateTime now) {
    _requireUtc(now, 'now');
    _requireActionable(dose);
    if (dose.status == DoseStatus.tomado) {
      throw const DoseActionException(DoseActionError.alreadyTaken);
    }
    if (now.isBefore(dose.scheduledAt)) {
      throw const DoseActionException(DoseActionError.tooEarly);
    }
    if (dose.snoozeCount >= maximumSnoozes) {
      throw const DoseActionException(DoseActionError.snoozeLimit);
    }
    // Um alerta já ocorrido não é apagado por um adiamento tardio.
    return DoseOccurrence(
      scheduledAt: dose.scheduledAt,
      status: dose.status == DoseStatus.atrasado
          ? DoseStatus.atrasado
          : DoseStatus.adiado,
      snoozeCount: dose.snoozeCount + 1,
      snoozedUntil: now.add(snoozeDuration),
      version: dose.version + 1,
    );
  }

  static DoseOccurrence confirm(DoseOccurrence dose, DateTime now) {
    _requireUtc(now, 'now');
    _requireActionable(dose);
    // Repetição preserva a primeira confirmação; a baixa de estoque é uma
    // responsabilidade transacional adicional, a implementar na etapa 4.
    if (dose.status == DoseStatus.tomado) return dose;
    return DoseOccurrence(
      scheduledAt: dose.scheduledAt,
      status: DoseStatus.tomado,
      snoozeCount: dose.snoozeCount,
      snoozedUntil: dose.snoozedUntil,
      confirmedAt: now,
      version: dose.version + 1,
    );
  }

  static OverdueDecision evaluateOverdue({
    required DoseOccurrence dose,
    required int taskVersion,
    required DateTime now,
  }) {
    _requireUtc(now, 'now');
    if (taskVersion != dose.version) return OverdueDecision.obsoleteTask;
    if (dose.cancelled ||
        dose.status == DoseStatus.tomado ||
        dose.status == DoseStatus.ignorado ||
        dose.status == DoseStatus.atrasado) {
      return OverdueDecision.noChange;
    }
    return now.isBefore(dose.overdueAt)
        ? OverdueDecision.wait
        : OverdueDecision.markOverdue;
  }

  static void _requireActionable(DoseOccurrence dose) {
    if (dose.cancelled)
      throw const DoseActionException(DoseActionError.cancelled);
    if (dose.status == DoseStatus.ignorado) {
      throw const DoseActionException(DoseActionError.alreadyIgnored);
    }
  }
}

void _requireUtc(DateTime value, String name) {
  if (!value.isUtc)
    throw ArgumentError.value(value, name, 'Use um instante UTC.');
}
