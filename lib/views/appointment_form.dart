import 'package:material_ui/material_ui.dart';

import '../application/appointment_plan.dart';
import '../application/dose_sync.dart';
import '../models/consulta_model.dart';
import '../services/appointment_service.dart';
import '../services/firestore_service.dart';
import 'region_picker.dart';
import 'ui_components.dart';

class AppointmentForm extends StatefulWidget {
  const AppointmentForm({
    required this.repository,
    required this.elder,
    required this.actor,
    this.appointment,
    super.key,
  });
  final AppointmentRepository repository;
  final String elder, actor;
  final ConsultaModel? appointment;
  @override
  State<AppointmentForm> createState() => _AppointmentFormState();
}

class _AppointmentFormState extends State<AppointmentForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController description,
      place,
      specialty,
      instructions,
      zone;
  late final String id;
  late String type;
  late DateTime at;
  DateTime? fastingStart, night, morning;
  bool fasting = false, busy = false;
  String? message, opId, lastPayload;
  @override
  void initState() {
    super.initState();
    final a = widget.appointment;
    id = a?.id ?? operationId();
    description = TextEditingController(text: a?.description ?? '');
    place = TextEditingController(text: a?.place ?? '');
    specialty = TextEditingController(text: a?.specialty ?? '');
    instructions = TextEditingController(text: a?.instructions ?? '');
    zone = TextEditingController(text: a?.zone ?? 'America/Sao_Paulo');
    type = a?.type ?? 'consulta';
    at = a == null
        ? appointmentWall(
            DateTime.now().toUtc().add(const Duration(days: 2)),
            zone.text,
          )
        : appointmentWall(a.at, a.zone);
    at = DateTime(at.year, at.month, at.day, at.hour, at.minute);
    fasting = a?.fasting ?? false;
    fastingStart = a?.fastingStart == null
        ? null
        : appointmentWall(a!.fastingStart!, a.zone);
    if (a != null) {
      final reminders = a.fastingReminders;
      if (reminders.isNotEmpty) night = appointmentWall(reminders[0], a.zone);
      if (reminders.length > 1) morning = appointmentWall(reminders[1], a.zone);
    }
  }

  @override
  void dispose() {
    for (final c in [description, place, specialty, instructions, zone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> pick(DateTime current) async {
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: w!,
      ),
    );
    return time == null
        ? null
        : DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (widget.repository.currentActor != widget.actor) {
        throw const ClinicalFailure('unauthenticated');
      }
      final instant = appointmentInstant(at, zone.text);
      if (!instant.isAfter(DateTime.now().toUtc())) {
        throw const FormatException('Escolha uma data e hora futuras.');
      }
      DateTime? start;
      final reminders = <DateTime>[];
      if (fasting) {
        if (fastingStart == null) {
          throw const FormatException(
            'Informe quando o jejum deve começar, conforme a orientação recebida.',
          );
        }
        start = appointmentInstant(fastingStart!, zone.text);
        for (final t in [night, morning].whereType<DateTime>()) {
          reminders.add(appointmentInstant(t, zone.text));
        }
        if (!start.isBefore(instant) ||
            reminders.any((t) => !t.isBefore(instant))) {
          throw const FormatException(
            'O início do jejum e os avisos precisam ser anteriores ao exame.',
          );
        }
        if (reminders.toSet().length != reminders.length) {
          throw const FormatException(
            'Escolha horários diferentes para os avisos.',
          );
        }
      }
      final data = <String, dynamic>{
        'tipo': type,
        'descricao': description.text.trim(),
        'local': place.text.trim(),
        'especialidade': specialty.text.trim(),
        'fuso': zone.text,
        'horario_local': civilTime(at),
        'data_hora': instant.toIso8601String(),
        'requer_jejum': fasting,
        'instrucoes_jejum': fasting ? instructions.text.trim() : '',
        'inicio_jejum': start?.toIso8601String(),
        'avisos_jejum': reminders.map((t) => t.toIso8601String()).toList(),
      };
      // Mesma operacao pode ser repetida depois de perda de resposta; alteracao ganha novo ID.
      final payload = data.toString();
      if (lastPayload != payload) {
        opId = operationId();
        lastPayload = payload;
      }
      await widget.repository.save({
        'elder': widget.elder,
        'appointmentId': id,
        'expectedVersion': widget.appointment?.version ?? 0,
        'opId': opId,
        'originActor': widget.actor,
        'appointment': data,
      });
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (e) {
      if (mounted) setState(() => message = e.message);
    } on ClinicalFailure catch (e) {
      if (mounted) setState(() => message = appointmentFailure(e.code));
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Não foi possível salvar. Confira a conexão; os campos foram preservados.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    TextEditingController c,
    String label,
    int max, {
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: TextFormField(
      controller: c,
      enabled: !busy,
      maxLength: max,
      maxLines: null,
      decoration: InputDecoration(labelText: label),
      validator: (s) => required && (s?.trim().isEmpty ?? true)
          ? 'Preencha este campo.'
          : null,
    ),
  );
  Widget timeButton(
    String label,
    DateTime value,
    void Function(DateTime) set,
  ) => OutlinedButton(
    onPressed: busy
        ? null
        : () async {
            final next = await pick(value);
            if (next != null && mounted) setState(() => set(next));
          },
    child: Text('$label: ${friendlyDateTime(civilTime(value))}'),
  );
  @override
  Widget build(BuildContext context) => TaskPage(
    title: widget.appointment == null
        ? 'Novo compromisso'
        : 'Editar compromisso',
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Dados do compromisso'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in {
                  'consulta': 'Consulta',
                  'exame': 'Exame',
                }.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: type == entry.key,
                    onSelected: busy
                        ? null
                        : (_) => setState(() {
                            type = entry.key;
                            if (type == 'consulta') fasting = false;
                          }),
                  ),
              ],
            ),
            field(description, 'Descrição', 120),
            field(place, 'Local', 200),
            field(specialty, 'Especialidade (opcional)', 100, required: false),
            timeButton('Data e hora', at, (v) => at = v),
            RegionPicker(controller: zone, enabled: !busy),
            const Text(
              'Os horários seguem a região selecionada, mesmo durante viagens.',
            ),
            const SizedBox(height: 20),
            if (type == 'exame') ...[
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        fasting = !fasting;
                        if (fasting) {
                          night = DateTime(at.year, at.month, at.day - 1, 20);
                          final candidate = DateTime(
                            at.year,
                            at.month,
                            at.day,
                            6,
                          );
                          morning = candidate.isBefore(at) ? candidate : null;
                        }
                      }),
                child: Text(
                  fasting
                      ? 'Jejum: necessário — desativar'
                      : 'Informar preparo com jejum',
                ),
              ),
              if (fasting) ...[
                const StatusNotice(
                  'Copie a orientação recebida do profissional ou laboratório. O aplicativo não determina duração nem condições do jejum.',
                  warning: true,
                ),
                field(instructions, 'Instruções recebidas para o jejum', 500),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final value = await pick(
                            fastingStart ?? DateTime(at.year, at.month, at.day),
                          );
                          if (value != null && mounted) {
                            setState(() => fastingStart = value);
                          }
                        },
                  child: Text(
                    fastingStart == null
                        ? 'Informar início do jejum'
                        : 'Início do jejum: ${friendlyDateTime(civilTime(fastingStart!))}',
                  ),
                ),
                const Text(
                  'Avisos adicionais de preparo. Confira os horários antes de salvar.',
                ),
                for (final isNight in [true, false]) ...[
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            if (isNight) {
                              night = night == null
                                  ? DateTime(at.year, at.month, at.day - 1, 20)
                                  : null;
                            } else {
                              morning = morning == null
                                  ? DateTime(at.year, at.month, at.day, 6)
                                  : null;
                            }
                          }),
                    child: Text(
                      '${isNight ? 'Noite anterior' : 'Manhã do exame'}: ${(isNight ? night : morning) == null ? 'adicionar aviso' : 'remover aviso'}',
                    ),
                  ),
                  if ((isNight ? night : morning) != null)
                    timeButton(
                      isNight ? 'Aviso da noite' : 'Aviso da manhã',
                      (isNight ? night : morning)!,
                      (v) {
                        if (isNight) {
                          night = v;
                        } else {
                          morning = v;
                        }
                      },
                    ),
                ],
              ],
            ],
            const SizedBox(height: 16),
            const Text(
              'Lembretes com 24 horas e 2 horas de antecedência serão preparados no celular do idoso quando ele atualizar a agenda. Horários já passados não geram avisos retroativos.',
            ),
            if (message != null) StatusNotice(message!, warning: true),
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(busy ? 'Salvando…' : 'Salvar compromisso'),
            ),
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Voltar sem salvar'),
            ),
          ],
        ),
      ),
    ],
  );
}

String appointmentFailure(String code) => switch (code) {
  'permission-denied' =>
    'Você não tem acesso para alterar esta agenda. Confira o vínculo.',
  'unauthenticated' => 'Entre novamente na conta de origem antes de continuar.',
  'failed-precondition' => 'O compromisso foi alterado ou cancelado. Volte e atualize a agenda antes de editar.',
  'invalid-argument' => 'Revise os campos, a região e os horários. Jejum e avisos devem anteceder o exame.',
  'resource-exhausted' =>
    'Muitas tentativas. Aguarde um minuto e atualize a agenda.',
  _ => 'Sem confirmação do servidor. Mantenha o computador e a conexão USB ativos. Atualize a agenda para conferir se a operação foi recebida antes de repetir.',
};
