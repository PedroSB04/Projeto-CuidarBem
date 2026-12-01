import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../application/clinical_cubit.dart';
import '../application/session_cubit.dart';
import '../models/clinical_models.dart';
import '../services/clinical_service.dart';
import '../services/firestore_service.dart';
import 'accessible_scroll_view.dart';
import 'section_navigation.dart';
import 'treatment_form.dart';
import 'idoso/alarme_modal.dart';

class ClinicalScreen extends StatefulWidget {
  const ClinicalScreen({
    required this.session,
    required this.actor,
    required this.elder,
    required this.canManage,
    super.key,
  });
  final ClinicalSession session;
  final String actor, elder;
  final bool canManage;
  @override
  State<ClinicalScreen> createState() => _ClinicalScreenState();
}

class _ClinicalScreenState extends State<ClinicalScreen>
    with WidgetsBindingObserver {
  ClinicalCubit? cubit;
  StreamSubscription<void>? account;
  String? error;
  bool acting = false;
  int page = 0;
  int section = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    account = widget.session.service.auth.authStateChanges().map((_) {}).listen(
      (_) {
        if (widget.session.service.currentActor != widget.actor && mounted) {
          Navigator.pop(context);
        }
      },
    );
    open();
  }

  Future<void> open() async {
    try {
      final local = await widget.session.store(widget.actor);
      if (!mounted) return;
      final next = ClinicalCubit(
        widget.actor,
        widget.elder,
        local,
        widget.session.service,
        onLocalChange: widget.session.updateAlarms,
      );
      setState(() {
        cubit = next;
        error = null;
      });
      await next.start();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Não foi possível abrir o armazenamento seguro. Nenhuma ação foi descartada.',
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(cubit?.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(account?.cancel());
    if (cubit != null) widget.session.draining(cubit!.close());
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (acting) return;
    setState(() {
      acting = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is SafeFailure ? e.message : 'Operação não concluída. Atualize e confira o acesso, os campos e a conexão.',
        );
      }
    } finally {
      if (mounted) setState(() => acting = false);
    }
  }

  Future<String?> reason(String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'Motivo da ação'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    // O diálogo termina a animação antes de descartar seu controlador.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    return result;
  }

  Future<bool> confirmDialog(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> edit([Map<String, dynamic>? med]) async {
    await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => TreatmentForm(
          elder: widget.elder,
          service: widget.session.service,
          medication: med,
        ),
      ),
    );
    await cubit?.refresh();
  }

  Future<void> movement(Map<String, dynamic> med) async {
    final controller = TextEditingController();
    final amount = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Reposição ou ajuste'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText:
                'Quantidade em ${med['unidade_estoque']} (negativa para retirar)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (amount == null || !mounted) return;
    final delta = parseQuantity(amount, signed: true);
    final why = await reason('Motivo da movimentação');
    if (why == null) return;
    final local = cubit!.local;
    final id = operationId();
    await local.enqueue(
      DoseOperation(
        actor: widget.actor,
        id: id,
        data: {
          'elder': widget.elder,
          'medId': med['id'],
          'opId': id,
          'delta': delta,
          'reason': why,
        },
      ),
    );
    await cubit!.refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : AppBar(
            title: Text(
              widget.canManage ? 'Acompanhamento' : 'Meus medicamentos',
            ),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                .clamp(56, double.infinity),
          ),
    body: SafeArea(
      child: cubit == null
          ? AccessibleScrollView(
              child: Column(
                children: [
                  Text(error ?? 'Abrindo armazenamento seguro…'),
                  if (error != null)
                    FilledButton(
                      onPressed: open,
                      child: const Text('Tentar novamente'),
                    ),
                ],
              ),
            )
          : BlocBuilder<ClinicalCubit, ClinicalState>(
              bloc: cubit,
              builder: (context, state) {
                final snapshot = state.snapshot;
                final visible =
                    snapshot?.doses
                        .where(
                          (d) =>
                              d['cancelado'] != true &&
                              (section == 3
                                  ? ['tomado', 'ignorado'].contains(d['status'])
                                  : ![
                                      'tomado',
                                      'ignorado',
                                    ].contains(d['status'])),
                        )
                        .toList() ??
                    [];
                const size = 10;
                final current = page.clamp(
                  0,
                  visible.isEmpty ? 0 : (visible.length - 1) ~/ size,
                );
                Widget button(String label, Future<void> Function() action) =>
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: FilledButton(
                        onPressed: acting ? null : () => run(action),
                        child: Text(label),
                      ),
                    );
                return AccessibleScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        state.online ? 'Informações atualizadas.' : 'Mostrando informações salvas neste celular. Ações pendentes ainda precisam ser enviadas.',
                      ),
                      button('Atualizar informações', cubit!.refresh),
                      SectionNavigation(
                        labels: [
                          'Doses pendentes',
                          'Tratamentos e estoque',
                          widget.canManage
                              ? 'Informações de atualização'
                              : 'Configurar lembretes',
                          'Histórico de doses',
                        ],
                        selected: section,
                        onSelected: (value) => setState(() {
                          section = value;
                          page = 0;
                        }),
                      ),
                      if (section == 2) ...[
                        if (snapshot != null)
                          Text(
                            'Última atualização: ${snapshot.receivedAt.toLocal()}. Horários das doses usam o fuso indicado.',
                          ),
                        const Text(
                          'Abra os lembretes para conferir as permissões e o período preparado neste aparelho.',
                        ),
                        if (!widget.canManage) ...[
                          Text(
                            widget.session.alarms?.status ?? 'Serviço de lembretes indisponível neste ambiente.',
                          ),
                          if (widget.session.alarms?.horizon != null)
                            Text(
                              'Lembretes preparados até ${widget.session.alarms!.horizon!.toLocal()}. Abra o aplicativo para renovar.',
                            ),
                          button('Autorizar notificações', () async {
                            await widget.session.alarms?.native
                                .requestNotifications();
                            await widget.session.updateAlarms();
                            if (mounted) setState(() {});
                          }),
                          button('Autorizar precisão no Android', () async {
                            await widget.session.alarms?.native.requestExact();
                            await widget.session.updateAlarms();
                            if (mounted) setState(() {});
                          }),
                          button('Preparar lembretes neste aparelho', () async {
                            await widget.session.updateAlarms();
                            if (mounted) setState(() {});
                          }),
                          button('Ativar destaque na tela bloqueada', () async {
                            await widget.session.alarms?.native
                                .requestFullScreen();
                            await cubit!.local.write('alarm_settings', {
                              'full_screen': true,
                            });
                            await widget.session.updateAlarms();
                            if (mounted) setState(() {});
                          }),
                          button('Usar apenas notificação padrão', () async {
                            await cubit!.local.write('alarm_settings', {
                              'full_screen': false,
                            });
                            await widget.session.updateAlarms();
                            if (mounted) setState(() {});
                          }),
                        ],
                      ],
                      if (state.message != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(state.message!),
                        ),
                      if (error != null)
                        Semantics(liveRegion: true, child: Text(error!)),
                      for (final op in state.operations.where(
                        (o) =>
                            o.elder == widget.elder &&
                            [
                              OperationStatus.pending,
                              OperationStatus.rejected,
                            ].contains(o.status),
                      )) ...[
                        Text(
                          '${op.isStock
                              ? 'Movimentação de estoque'
                              : op.data['action'] == 'tomado'
                              ? 'Tomada'
                              : op.data['action'] == 'adiado'
                              ? 'Adiamento'
                              : 'Dose ignorada'}: ${op.status == OperationStatus.pending ? 'Pendente de confirmação do servidor' : 'Rejeitada pelo servidor; ação não confirmada'}.',
                        ),
                        if (op.status == OperationStatus.rejected)
                          button(
                            'Reconhecer rejeição e procurar responsável',
                            () => cubit!.review(op.id),
                          ),
                      ],
                      if (section == 1) ...[
                        if (widget.canManage && state.online)
                          button('Cadastrar tratamento', () => edit()),
                        Text(
                          'Medicamentos',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (snapshot?.medications.isEmpty == true)
                          const Text('Nenhum tratamento cadastrado.'),
                        for (final med
                            in snapshot?.medications ??
                                <Map<String, dynamic>>[]) ...[
                          Text(
                            '${med['nome_remedio']} — ${med['ativo'] == true ? 'Ativo' : 'Arquivado'}',
                          ),
                          Text('${med['dosagem']}. ${med['instrucoes_uso']}'),
                          Text(
                            'Estoque: ${quantity(med['estoque_milesimos'] as int)} ${med['unidade_estoque']}. Consumo por dose: ${quantity(med['consumo_milesimos'] as int)}.',
                          ),
                          if (med['estoque_baixo'] == true)
                            const Text(
                              'Estoque baixo. Providencie reposição com o responsável.',
                            ),
                          if (widget.canManage && state.online) ...[
                            button(
                              'Editar ${med['nome_remedio']}',
                              () => edit(med),
                            ),
                            button(
                              'Movimentar estoque de ${med['nome_remedio']}',
                              () => movement(med),
                            ),
                            if (med['ativo'] == true)
                              button(
                                'Arquivar ${med['nome_remedio']}',
                                () async {
                                  if (await confirmDialog(
                                    'Arquivar tratamento?',
                                    'As doses futuras pendentes serão canceladas. O histórico será preservado.',
                                  )) {
                                    await widget.session.service.call(
                                      'archiveTreatment',
                                      {
                                        'elder': widget.elder,
                                        'medId': med['id'],
                                        'expectedVersion': med['versao'],
                                      },
                                    );
                                    await cubit!.refresh();
                                  }
                                },
                              ),
                          ],
                          const Divider(),
                        ],
                      ],
                      if (section == 0 || section == 3) ...[
                        Text(
                          'Doses — página ${current + 1}',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (visible.isEmpty)
                          const Text('Nenhuma dose disponível neste período.'),
                        for (final dose
                            in visible.skip(current * size).take(size)) ...[
                          Text(
                            '${dose['nome_remedio']} — ${dose['horario_local']} (${dose['fuso']})',
                          ),
                          Text('${dose['dosagem']}. ${dose['instrucoes_uso']}'),
                          Text(
                            'Estado no servidor: ${dose['status'] == 'ignorado' ? 'ignorado — não tomado' : dose['status']}.',
                          ),
                          if ((dose['falta_estoque_milesimos'] as int? ?? 0) >
                              0)
                            const Text(
                              'Tomada registrada com divergência de estoque. Informe o responsável.',
                            ),
                          if (![
                                'tomado',
                                'ignorado',
                              ].contains(dose['status']) &&
                              !state.operations.any(
                                (o) =>
                                    o.dose == dose['id'] &&
                                    o.data['action'] != 'adiado' &&
                                    [
                                      OperationStatus.pending,
                                      OperationStatus.rejected,
                                    ].contains(o.status),
                              )) ...[
                            button(
                              'Registrar tomada de ${dose['nome_remedio']} em ${dose['horario_local']}',
                              () async {
                                final why = widget.canManage
                                    ? await reason('Confirmar tomada assistida')
                                    : await confirmDialog(
                                        'Registrar tomada?',
                                        'Confirme somente se a dose de ${dose['nome_remedio']} prevista para ${dose['horario_local']} foi tomada.',
                                      )
                                    ? ''
                                    : null;
                                if (why != null) {
                                  await cubit!.confirm(
                                    dose['id'] as String,
                                    'tomado',
                                    why,
                                  );
                                }
                              },
                            ),
                            button(
                              'Registrar dose não tomada de ${dose['nome_remedio']} em ${dose['horario_local']}',
                              () async {
                                final why = await reason(
                                  'Por que não foi tomada?',
                                );
                                if (why != null) {
                                  await cubit!.confirm(
                                    dose['id'] as String,
                                    'ignorado',
                                    why,
                                  );
                                }
                              },
                            ),
                          ],
                          if (!widget.canManage &&
                              dose['cancelado'] != true &&
                              !['tomado', 'ignorado'].contains(dose['status']))
                            button(
                              'Abrir lembrete de ${dose['nome_remedio']} em ${dose['horario_local']}',
                              () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => AlarmeModal(
                                      session: widget.session,
                                      dose: dose['id'] as String,
                                    ),
                                  ),
                                );
                                await cubit!.refresh();
                              },
                            ),
                          const Divider(),
                        ],
                        if (current > 0)
                          button(
                            'Página anterior de doses',
                            () async => setState(() => page = current - 1),
                          ),
                        if ((current + 1) * size < visible.length)
                          button(
                            'Próxima página de doses',
                            () async => setState(() => page = current + 1),
                          ),
                      ],
                      button('Voltar', () async => Navigator.pop(context)),
                    ],
                  ),
                );
              },
            ),
    ),
  );
}
