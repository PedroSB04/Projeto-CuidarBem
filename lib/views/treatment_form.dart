import 'package:material_ui/material_ui.dart';

import '../application/treatment_dates.dart';
import '../models/clinical_models.dart';
import '../services/clinical_service.dart';
import '../services/firestore_service.dart';
import 'accessible_scroll_view.dart';

class TreatmentForm extends StatefulWidget {
  const TreatmentForm({
    required this.elder,
    required this.service,
    this.medication,
    super.key,
  });
  final String elder;
  final ClinicalService service;
  final Map<String, dynamic>? medication;
  @override
  State<TreatmentForm> createState() => _TreatmentFormState();
}

class _TreatmentFormState extends State<TreatmentForm> {
  final fields = <String, TextEditingController>{};
  late final String medId;
  bool busy = false;
  String? message;
  static const labels = {
    'nome_remedio': 'Nome do medicamento',
    'dosagem': 'Dosagem conforme receita',
    'instrucoes_uso': 'Instruções cadastradas',
    'unidade_estoque': 'Unidade do estoque (ex.: comprimido, mL)',
    'consumo_milesimos': 'Quantidade consumida por dose',
    'estoque_inicial_milesimos': 'Estoque inicial',
    'estoque_minimo_milesimos': 'Avisar quando estoque chegar a',
    'horarios': 'Horários HH:mm separados por vírgula',
    'dias': 'Dias: segunda=1 a domingo=7, separados por vírgula',
    'inicio': 'Início AAAA-MM-DD',
    'fim': 'Fim AAAA-MM-DD (opcional)',
    'fuso': 'Fuso IANA (ex.: America/Sao_Paulo)',
  };
  @override
  void initState() {
    super.initState();
    final med = widget.medication;
    medId = med?['id'] as String? ?? operationId();
    for (final key in labels.keys) {
      final value = med?[key];
      fields[key] = TextEditingController(
        text: key == 'estoque_inicial_milesimos'
            ? '0'
            : key.endsWith('_milesimos')
            ? quantity(value as int? ?? 0)
            : value is List
            ? value.join(',')
            : value?.toString() ?? (key == 'dias' ? '1,2,3,4,5,6,7' : ''),
      );
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      validateTreatmentDates(fields['inicio']!.text, fields['fim']!.text);
      final data = <String, dynamic>{};
      for (final key in labels.keys) {
        final value = fields[key]!.text.trim();
        data[key] = key.endsWith('_milesimos')
            ? parseQuantity(value)
            : key == 'horarios'
            ? value.split(',').map((s) => s.trim()).toList()
            : key == 'dias'
            ? value.split(',').map((s) => int.parse(s.trim())).toList()
            : key == 'fim' && value.isEmpty
            ? null
            : value;
      }
      final result = await widget.service.call('saveTreatment', {
        'elder': widget.elder,
        'medId': medId,
        'expectedVersion': widget.medication?['versao'] ?? 0,
        'treatment': data,
      });
      if (!mounted) return;
      final warnings = result['avisos_fuso'] as List? ?? [];
      if (warnings.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: const Text('Horário inexistente no fuso'),
            content: Text(
              'Estas ocorrências não foram criadas: ${warnings.join(', ')}. Revise o tratamento.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendi'),
              ),
            ],
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (error) {
      if (mounted) setState(() => message = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Não foi possível salvar. Confira campos, acesso e conexão. Se houve interrupção, volte e atualize antes de editar novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : AppBar(
            title: const Text('Tratamento'),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                .clamp(56, double.infinity),
          ),
    body: SafeArea(
      child: AccessibleScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Transcreva a orientação do profissional responsável. A quantidade de estoque é independente do texto da dosagem.',
            ),
            for (final entry in labels.entries)
              if (widget.medication == null ||
                  entry.key != 'estoque_inicial_milesimos')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: TextField(
                    controller: fields[entry.key],
                    enabled:
                        !busy &&
                        !(widget.medication != null &&
                            entry.key == 'unidade_estoque'),
                    decoration: InputDecoration(labelText: entry.value),
                    minLines: 1,
                    maxLines: entry.key == 'instrucoes_uso' ? 4 : 1,
                  ),
                ),
            if (message != null)
              Semantics(liveRegion: true, child: Text(message!)),
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(busy ? 'Salvando…' : 'Salvar tratamento'),
            ),
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Voltar sem salvar'),
            ),
          ],
        ),
      ),
    ),
  );
}
