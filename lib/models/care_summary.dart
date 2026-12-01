class CareSummary {
  const CareSummary({
    required this.total,
    required this.taken,
    required this.onTime,
    required this.lateTaken,
    required this.unknownTime,
    required this.ignored,
    required this.waiting,
    required this.alerts,
    required this.lowStock,
  });
  final int total,
      taken,
      onTime,
      lateTaken,
      unknownTime,
      ignored,
      waiting,
      alerts,
      lowStock;
  double? get adherence => total == 0 ? null : taken * 100 / total;
  factory CareSummary.calculate(
    List<Map<String, dynamic>> doses,
    List<Map<String, dynamic>> medications,
    int alerts,
    DateTime now,
  ) {
    var total = 0,
        taken = 0,
        onTime = 0,
        lateTaken = 0,
        unknownTime = 0,
        ignored = 0,
        waiting = 0;
    final start = now.toUtc().subtract(const Duration(days: 7));
    for (final dose in doses) {
      final scheduled = dose['horario_previsto'] as DateTime?;
      if (dose['cancelado'] == true ||
          scheduled == null ||
          scheduled.isBefore(start) ||
          scheduled.isAfter(now)) {
        continue;
      }
      total++;
      if (dose['status'] == 'tomado') {
        taken++;
        final received = dose['recebido_em'] as DateTime?;
        final snoozed = dose['adiado_ate'] as DateTime?;
        var deadline = scheduled.add(const Duration(minutes: 30));
        if (snoozed != null &&
            snoozed.add(const Duration(minutes: 15)).isAfter(deadline)) {
          deadline = snoozed.add(const Duration(minutes: 15));
        }
        if (received == null) {
          unknownTime++;
        } else if (!received.isBefore(deadline)) {
          lateTaken++;
        } else {
          onTime++;
        }
      } else if (dose['status'] == 'ignorado') {
        ignored++;
      } else {
        waiting++;
      }
    }
    return CareSummary(
      total: total,
      taken: taken,
      onTime: onTime,
      lateTaken: lateTaken,
      unknownTime: unknownTime,
      ignored: ignored,
      waiting: waiting,
      alerts: alerts,
      lowStock: medications
          .where((m) => m['ativo'] == true && m['estoque_baixo'] == true)
          .length,
    );
  }
}
