import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import '../models/consulta_model.dart';

bool _zonesReady = false;
void prepareAppointmentZones() {
  if (!_zonesReady) {
    data.initializeTimeZones();
    _zonesReady = true;
  }
}

/// Converte horario civil escolhido; recusa normalizacao de lacunas de horario de verao.
DateTime appointmentInstant(DateTime wall, String zone) {
  prepareAppointmentZones();
  try {
    final at = tz.TZDateTime(
      tz.getLocation(zone),
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
    );
    if (at.year != wall.year ||
        at.month != wall.month ||
        at.day != wall.day ||
        at.hour != wall.hour ||
        at.minute != wall.minute) {
      throw const FormatException(
        'Este horário não existe na região escolhida.',
      );
    }
    return at.toUtc();
  } on tz.LocationNotFoundException {
    throw const FormatException('Escolha uma região válida para os horários.');
  }
}

DateTime appointmentWall(DateTime instant, String zone) {
  prepareAppointmentZones();
  final at = tz.TZDateTime.from(instant, tz.getLocation(zone));
  return DateTime(at.year, at.month, at.day, at.hour, at.minute);
}

String civilTime(DateTime wall) =>
    '${wall.year.toString().padLeft(4, '0')}-${wall.month.toString().padLeft(2, '0')}-${wall.day.toString().padLeft(2, '0')}T${wall.hour.toString().padLeft(2, '0')}:${wall.minute.toString().padLeft(2, '0')}';

class AppointmentReminder {
  const AppointmentReminder(this.key, this.appointment, this.kind, this.when);
  final String key, appointment, kind;
  final DateTime when;
}

List<AppointmentReminder> appointmentPlan(
  List<ConsultaModel> appointments,
  DateTime now,
) {
  final result = <AppointmentReminder>[];
  for (final a in appointments) {
    if (a.canceled || !a.at.isAfter(now)) continue;
    final times = <DateTime, String>{
      a.at.subtract(const Duration(hours: 24)): '24h',
      a.at.subtract(const Duration(hours: 2)): '2h',
      if (a.fasting)
        for (final t in a.fastingReminders) t: 'jejum',
      if (a.fasting && a.fastingStart != null) a.fastingStart!: 'inicio_jejum',
    };
    for (final entry in times.entries) {
      if (entry.key.isAfter(now) && entry.key.isBefore(a.at)) {
        result.add(
          AppointmentReminder(
            '${a.id}:${a.version}:${entry.value}:${entry.key.millisecondsSinceEpoch}',
            a.id,
            entry.value,
            entry.key,
          ),
        );
      }
    }
  }
  result.sort((a, b) => a.when.compareTo(b.when));
  return result;
}
