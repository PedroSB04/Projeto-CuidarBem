import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/clinical_cubit.dart';
import '../../models/clinical_models.dart';
import '../../services/clinical_service.dart';
import '../../services/tts_service.dart';
import '../accessible_scroll_view.dart';
import '../ui_components.dart';
import '../dose_details_screen.dart';
import '../dose_confirmation_screen.dart';
import 'dose_action_buttons.dart';
import '../../application/alarm_plan.dart';

class AlarmeModal extends StatefulWidget {
  const AlarmeModal({required this.session, required this.dose, super.key});
  final ClinicalSession session;
  final String dose;
  @override
  State<AlarmeModal> createState() => _AlarmeModalState();
}

class _AlarmeModalState extends State<AlarmeModal> with WidgetsBindingObserver {
  ClinicalCubit? cubit;
  final voice = TtsService();
  final sound = AudioPlayer();
  String? message;
  bool busy = false, autoVoice = false;
  StreamSubscription<dynamic>? account;
  @override
  void initState() {
    super.initState();
    widget.session.visibleAlarm = widget.dose;
    WidgetsBinding.instance.addObserver(this);
    unawaited(load());
  }

  Future<void> load() async {
    try {
      final actor = widget.session.service.currentActor;
      if (actor == null) throw StateError('Conta indisponível.');
      account = widget.session.service.auth.authStateChanges().listen((user) {
        if (mounted && user?.uid != actor) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
      final local = await widget.session.store(actor);
      if ((await local.read('profile'))?['tipo_perfil'] != 'Idoso') {
        throw StateError('Perfil indisponível.');
      }
      if (!mounted) return;
      final next = ClinicalCubit(
        actor,
        actor,
        local,
        widget.session.service,
        onLocalChange: widget.session.updateAlarms,
      );
      setState(() => cubit = next);
      await next.start();
      autoVoice = (await local.read('voice_settings'))?['enabled'] == true;
      if (mounted && autoVoice && !MediaQuery.accessibleNavigationOf(context)) {
        await speak();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Não foi possível abrir este lembrete. Acesse seus tratamentos na conta de origem.',
        );
      }
    }
  }

  Map<String, dynamic>? get dose => cubit?.state.snapshot?.doses
      .where((d) => d['id'] == widget.dose)
      .firstOrNull;
  Future<void> speak() async {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        MediaQuery.accessibleNavigationOf(context)) {
      setState(
        () => message = 'Use a leitura de tela ou leia as instruções abaixo.',
      );
      return;
    }
    final record = dose;
    if (record == null) return;
    if (!mayReadDoseInstructions(record, cubit!.state.operations)) {
      if (mounted) {
        setState(
          () => message = 'Há uma finalização ou ação registrada para esta dose. Confira o histórico antes de agir.',
        );
      }
      return;
    }
    try {
      await sound.stop();
      await voice.speak(
        'CuidarBem. Lembrete previsto para ${record['horario_local']}. ${record['nome_remedio']}. ${record['dosagem']}. ${record['instrucoes_uso']}',
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Voz pt-BR offline indisponível. Consulte as configurações de texto para fala do celular.',
        );
      }
    }
  }

  Future<void> action(String type) async {
    if (busy || cubit == null) return;
    setState(() => busy = true);
    try {
      await voice.stop();
      await sound.stop();
      var reason = '';
      if (type != 'adiado') {
        final record = dose;
        if (record == null || !mounted) return;
        final result = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (_) => DoseConfirmationScreen(
              dose: record,
              taken: type == 'tomado',
              caregiver: false,
            ),
          ),
        );
        if (result == null) return;
        reason = result;
      }
      await cubit!.confirm(widget.dose, type, reason);
      if (mounted) {
        setState(
          () => message = type == 'adiado'
              ? 'Adiamento salvo neste aparelho. Confira a sincronização.'
              : 'Registro salvo neste celular. Confira a confirmação abaixo.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Ação não concluída. Confira o estado da dose e a fila antes de tentar novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(voice.stop());
      unawaited(sound.stop());
    }
  }

  @override
  void dispose() {
    if (widget.session.visibleAlarm == widget.dose) {
      widget.session.visibleAlarm = null;
    }
    unawaited(account?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    unawaited(voice.stop());
    unawaited(sound.dispose());
    if (cubit != null) widget.session.draining(cubit!.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: needsReadableHeading(context)
        ? null
        : AppBar(
            title: const Text('Lembrete de dose'),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                .clamp(56, double.infinity),
          ),
    body: SafeArea(
      child: cubit == null
          ? AccessibleScrollView(
              title: needsReadableHeading(context) ? 'Lembrete de dose' : null,
              showBack: needsReadableHeading(context),
              child: Text(message ?? 'Abrindo lembrete…'),
            )
          : BlocBuilder<ClinicalCubit, ClinicalState>(
              bloc: cubit,
              builder: (context, state) {
                final record = dose;
                var canSnooze = false;
                if (record != null) {
                  try {
                    nextSnooze(
                      record,
                      state.operations,
                      DateTime.now().toUtc(),
                    );
                    canSnooze = true;
                  } on FormatException {
                    /* Exibir controle desativado. */
                  }
                }
                final finished =
                    record == null ||
                    record['cancelado'] == true ||
                    ['tomado', 'ignorado'].contains(record['status']);
                final pending = state.operations.any(
                  (o) =>
                      o.dose == widget.dose &&
                      ['tomado', 'ignorado'].contains(o.data['action']) &&
                      [
                        OperationStatus.pending,
                        OperationStatus.processed,
                        OperationStatus.rejected,
                      ].contains(o.status),
                );
                final rejected = state.operations.any(
                  (o) =>
                      o.dose == widget.dose &&
                      o.status == OperationStatus.rejected,
                );
                return AccessibleScrollView(
                  title: needsReadableHeading(context)
                      ? 'Lembrete de dose'
                      : null,
                  showBack: needsReadableHeading(context),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        state.online ? 'Dados atualizados pelo servidor.' : 'Dados deste aparelho. Uma confirmação feita em outro aparelho pode ainda não aparecer.',
                      ),
                      if (record != null) ...[
                        Text(
                          '${record['nome_remedio']}',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text('${record['dosagem']}'),
                        Text('${record['instrucoes_uso']}'),
                        Text(
                          'Horário: ${friendlyDateTime(record['horario_local'] as String?)} • ${record['fuso']}',
                        ),
                        StatusNotice(doseProgress(record, state.operations)),
                      ],
                      if (finished)
                        const Text(
                          'Dose finalizada, cancelada ou indisponível. Confira seus tratamentos.',
                        ),
                      if (!finished && !pending)
                        DoseActionButtons(
                          description:
                              '${record['nome_remedio']}, ${record['dosagem']}, ${record['horario_local']}',
                          onTaken: busy ? null : () => action('tomado'),
                          onSnooze: busy || !canSnooze
                              ? null
                              : () => action('adiado'),
                        ),
                      if (!finished && !pending)
                        TextButton(
                          onPressed: busy ? null : () => action('ignorado'),
                          child: const Text('Não tomei esta dose'),
                        ),
                      if (!finished && !canSnooze)
                        const Text(
                          'Adiamento disponível a partir do horário previsto, até duas vezes por dose.',
                        ),
                      if (pending)
                        const Text(
                          'Esta dose já tem um registro neste celular. Não registre novamente; acompanhe o estado acima.',
                        ),
                      if (rejected)
                        const Text(
                          'Ação rejeitada pelo servidor. A dose não foi confirmada. Volte aos tratamentos para revisar as ações.',
                        ),
                      if (message != null && !rejected)
                        Semantics(liveRegion: true, child: Text(message!)),
                      if (state.message != null) Text(state.message!),
                      const Divider(height: 32),
                      const Text('Áudio e leitura'),
                      FilledButton(
                        onPressed:
                            busy ||
                                record == null ||
                                !mayReadDoseInstructions(
                                  record,
                                  state.operations,
                                )
                            ? null
                            : speak,
                        child: const Text('Ler instruções em voz alta'),
                      ),
                      FilledButton.tonal(
                        onPressed: () async {
                          await voice.stop();
                          await sound.stop();
                        },
                        child: const Text('Parar áudio'),
                      ),
                      ExpansionTile(
                        title: const Text('Opções de áudio'),
                        children: [
                          TextButton(
                            onPressed: () async {
                              await voice.stop();
                              await sound.play(AssetSource('alert.wav'));
                            },
                            child: const Text('Ouvir sinal de lembrete'),
                          ),
                        ],
                      ),
                      FilledButton.tonal(
                        onPressed: () async {
                          final value = !autoVoice;
                          await cubit!.local.write('voice_settings', {
                            'enabled': value,
                          });
                          if (mounted) setState(() => autoVoice = value);
                        },
                        child: Text(
                          'Voz automática ao abrir: ${autoVoice ? 'ativada' : 'desativada'}',
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Voltar'),
                      ),
                    ],
                  ),
                );
              },
            ),
    ),
  );
}
