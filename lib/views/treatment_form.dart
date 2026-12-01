import 'package:material_ui/material_ui.dart';

import '../application/treatment_dates.dart';
import '../application/dose_sync.dart';
import '../models/clinical_models.dart';
import '../services/clinical_service.dart';
import '../services/firestore_service.dart';
import 'accessible_scroll_view.dart';
import 'treatment_schedule_editor.dart';
import 'ui_components.dart';
import 'region_picker.dart';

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
  Map<String, String> errors = {};
  static const labels = {
    'nome_remedio': 'Nome do medicamento',
    'dosagem': 'Dosagem conforme receita',
    'instrucoes_uso': 'Instruções cadastradas',
    'unidade_estoque': 'Unidade do estoque (ex.: comprimido, mL)',
    'consumo_milesimos': 'Unidades usadas em cada dose',
    'estoque_inicial_milesimos': 'Quantidade disponível agora',
    'estoque_minimo_milesimos': 'Avisar quando restarem',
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
      errors = {};
    });
    try {
      final nextErrors = <String, String>{};
      for (final entry in {
        'nome_remedio': 100,
        'dosagem': 120,
        'unidade_estoque': 32,
      }.entries) {
        final text = fields[entry.key]!.text.trim();
        if (text.isEmpty || text.length > entry.value) {
          nextErrors[entry.key] =
              'Preencha este campo em até ${entry.value} caracteres.';
        }
      }
      for (final key in labels.keys.where(
        (key) => key.endsWith('_milesimos'),
      )) {
        try {
          final number = parseQuantity(fields[key]!.text);
          if (key == 'consumo_milesimos' && number == 0) {
            throw const FormatException(
              'A quantidade por dose deve ser maior que zero.',
            );
          }
        } on FormatException catch (e) {
          nextErrors[key] = e.message;
        }
      }
      if (nextErrors.isNotEmpty) {
        setState(() => errors = nextErrors);
        throw const FormatException(
          'Revise os campos destacados acima antes de salvar.',
        );
      }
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

  Widget input(String key) {
    const help = {
      'dosagem':
          'Copie a orientação da receita. Ex.: 50 mg ou meio comprimido.',
      'instrucoes_uso': 'Orientações adicionais da receita (opcional).',
      'unidade_estoque':
          'Como você conta o estoque. Ex.: comprimido, cápsula ou mL.',
      'consumo_milesimos':
          'Ex.: 0,5 para meio comprimido ou 1 para um comprimido.',
      'estoque_inicial_milesimos':
          'Total que você tem, na unidade escolhida. Ex.: 30.',
      'estoque_minimo_milesimos': 'Limite para lembrar da reposição. Ex.: 5.',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextField(
        controller: fields[key],
        enabled:
            !busy && !(widget.medication != null && key == 'unidade_estoque'),
        keyboardType: key.endsWith('_milesimos')
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: labels[key],
          helperText: help[key],
          helperMaxLines: 6,
          errorText: errors[key],
          errorMaxLines: 6,
        ),
        minLines: 1,
        maxLines: key == 'instrucoes_uso' ? 4 : 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar:
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
            needsReadableHeading(context)
        ? null
        : AppBar(
            title: const Text('Tratamento'),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                .clamp(56, double.infinity),
          ),
    body: SafeArea(
      child: AccessibleScrollView(
        title: needsReadableHeading(context) ? 'Tratamento' : null,
        showBack: needsReadableHeading(context),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Transcreva a orientação do profissional responsável. A quantidade de estoque é independente do texto da dosagem.',
            ),
            ContentCard(
              children: [
                Text(
                  '1. Medicamento',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                for (final key in ['nome_remedio', 'dosagem', 'instrucoes_uso'])
                  input(key),
              ],
            ),
            ContentCard(
              children: [
                Text(
                  '2. Quantidades e estoque',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Text(
                  'Estas quantidades controlam o estoque. A dosagem acima segue a receita.',
                ),
                for (final key in [
                  'unidade_estoque',
                  'consumo_milesimos',
                  'estoque_inicial_milesimos',
                  'estoque_minimo_milesimos',
                ])
                  if (widget.medication == null ||
                      key != 'estoque_inicial_milesimos')
                    input(key),
              ],
            ),
            ContentCard(
              children: [
                Text(
                  '3. Horários e período',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                TreatmentScheduleEditor(fields: fields, busy: busy),
                const SizedBox(height: 16),
                RegionPicker(controller: fields['fuso']!, enabled: !busy),
              ],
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
