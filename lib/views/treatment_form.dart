import 'package:material_ui/material_ui.dart';

import '../application/treatment_dates.dart';
import '../application/dose_sync.dart';
import '../models/clinical_models.dart';
import '../services/clinical_service.dart';
import '../services/firestore_service.dart';
import 'accessible_scroll_view.dart';
import 'treatment_schedule_editor.dart';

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
    'horarios': 'Horários',
    'dias': 'Dias da semana',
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
            : value?.toString() ??
                  (key == 'dias'
                      ? '1,2,3,4,5,6,7'
                      : key == 'fuso'
                      ? 'America/Sao_Paulo'
                      : ''),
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
      if (fields['horarios']!.text.isEmpty || fields['dias']!.text.isEmpty) {
        throw const FormatException(
          'Selecione ao menos um horário e um dia da semana.',
        );
      }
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
    } on ClinicalFailure catch (error) {
      if (mounted) {
        setState(
          () => message = switch (error.code) {
            'unavailable' || 'deadline-exceeded' => 'Sem resposta do servidor. Confira a internet. Na versão de teste por USB, mantenha o servidor local ligado e reconecte o aplicativo pelo script de conexão. Antes de repetir, volte e atualize para verificar se o tratamento foi salvo.',
            'unauthenticated' => 'Sua sessão precisa ser renovada. Entre novamente na conta e confira o tratamento antes de repetir.',
            'permission-denied' => 'Você não tem acesso para alterar este tratamento. Confira se o vínculo com o idoso continua ativo.',
            'invalid-argument' => 'O servidor recusou um campo. Confira nome, dosagem, unidade, quantidade por dose maior que zero, estoques e região/fuso.',
            'failed-precondition' => 'O tratamento pode ter sido alterado. Volte, atualize as informações e confira a versão atual antes de editar.',
            'resource-exhausted' => 'Muitas tentativas. Aguarde um minuto e confira o tratamento antes de tentar novamente.',
            _ =>
              'Falha do serviço (${error.code}). Volte e atualize para conferir se o tratamento foi salvo antes de repetir.',
          },
        );
      }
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
            Text(
              'Medicamento e estoque',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            for (final entry in labels.entries.where(
              (entry) => ![
                'inicio',
                'fim',
                'horarios',
                'dias',
                'fuso',
              ].contains(entry.key),
            ))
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
            const SizedBox(height: 24),
            TreatmentScheduleEditor(fields: fields, busy: busy),
            const SizedBox(height: 24),
            const Text(
              'Fuso dos horários: confira a região do tratamento. Altere se necessário.',
            ),
            TextField(
              controller: fields['fuso'],
              enabled: !busy,
              decoration: const InputDecoration(
                labelText: 'Região / fuso IANA',
              ),
            ),
            const SizedBox(height: 24),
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
