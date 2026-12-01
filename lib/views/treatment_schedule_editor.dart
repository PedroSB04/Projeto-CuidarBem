import 'package:material_ui/material_ui.dart';

/// Mantém o contrato ISO/IANA do servidor fora dos controles de data e horário.
class TreatmentScheduleEditor extends StatefulWidget {
  const TreatmentScheduleEditor({
    required this.fields,
    required this.busy,
    super.key,
  });
  final Map<String, TextEditingController> fields;
  final bool busy;
  @override
  State<TreatmentScheduleEditor> createState() =>
      _TreatmentScheduleEditorState();
}

class _TreatmentScheduleEditorState extends State<TreatmentScheduleEditor> {
  static const days = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];
  String value(String key) => widget.fields[key]!.text;
  void update(String key, String value) =>
      setState(() => widget.fields[key]!.text = value);
  List<String> get hours =>
      value('horarios').split(',').where((h) => h.isNotEmpty).toList();
  String displayDate(String key) {
    final date = DateTime.tryParse(value(key));
    if (date == null) {
      return key == 'inicio' ? 'Selecionar início' : 'Sem data de término';
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> pickDate(String key) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(value(key)) ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (selected != null && mounted) {
      update(
        key,
        '${selected.year.toString().padLeft(4, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}',
      );
    }
  }

  Future<void> addHour() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (selected != null && mounted) {
      final hour =
          '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
      update('horarios', ({...hours, hour}.toList()..sort()).join(','));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Quando tomar', style: Theme.of(context).textTheme.headlineSmall),
      const Text(
        'Cadastre somente os horários e dias orientados pelo profissional.',
      ),
      for (final hour in hours)
        TextButton(
          onPressed: widget.busy
              ? null
              : () => update('horarios', (hours..remove(hour)).join(',')),
          child: Text('Remover horário $hour'),
        ),
      FilledButton.tonal(
        onPressed: widget.busy || hours.length >= 6 ? null : addHour,
        child: const Text('Adicionar horário'),
      ),
      const Text('Dias da semana'),
      for (var index = 0; index < days.length; index++)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(days[index]),
          controlAffinity: ListTileControlAffinity.leading,
          value: value('dias').split(',').contains('${index + 1}'),
          onChanged: widget.busy
              ? null
              : (checked) {
                  final selected = value('dias')
                      .split(',')
                      .where((d) => d.isNotEmpty)
                      .toSet();
                  if (checked == true) {
                    selected.add('${index + 1}');
                  } else {
                    selected.remove('${index + 1}');
                  }
                  update('dias', (selected.toList()..sort()).join(','));
                },
        ),
      const SizedBox(height: 16),
      Text(
        'Período do tratamento',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      FilledButton.tonal(
        onPressed: widget.busy ? null : () => pickDate('inicio'),
        child: Text('Início: ${displayDate('inicio')}'),
      ),
      FilledButton.tonal(
        onPressed: widget.busy ? null : () => pickDate('fim'),
        child: Text('Fim: ${displayDate('fim')}'),
      ),
      if (value('fim').isNotEmpty)
        TextButton(
          onPressed: widget.busy ? null : () => update('fim', ''),
          child: const Text('Deixar sem data de término'),
        ),
    ],
  );
}
