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
import 'ui_components.dart';
import 'stock_movement_screen.dart';
import 'dose_details_screen.dart';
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
          Navigator.of(context).popUntil((route) => route.isFirst);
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
    final change = await Navigator.push<StockChange>(
      context,
      MaterialPageRoute(builder: (_) => StockMovementScreen(medication: med)),
    );
    if (change == null || !mounted) return;
    final id = operationId();
    await cubit!.local.enqueue(
      DoseOperation(
        actor: widget.actor,
        id: id,
        data: {
          'elder': widget.elder,
          'medId': med['id'],
          'opId': id,
          'delta': change.delta,
          'reason': change.reason,
        },
      ),
    );
    if (mounted) {
      setState(
        () => error =
            'Alteração salva no celular. Aguarde a confirmação do saldo.',
      );
    }
    await cubit!.refresh();
    final receipt = (await cubit!.local.operations())
        .where((op) => op.id == id)
        .firstOrNull;
    if (mounted) {
      setState(
        () => error = switch (receipt?.status) {
          OperationStatus.processed =>
            'Estoque atualizado. Confira o saldo do medicamento.',
          OperationStatus.rejected => 'O envio não foi aceito. Revise o registro em Sincronização e confira o saldo com o responsável.',
          _ =>
            'Alteração salva no celular. Aguardando confirmação do servidor.',
        },
      );
    }
  }

  Future<void> openDose(Map<String, dynamic> dose) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => widget.canManage
            ? DoseDetailsScreen(cubit: cubit!, id: dose['id'] as String)
            : AlarmeModal(session: widget.session, dose: dose['id'] as String),
      ),
    );
    await cubit!.refresh();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Doses', 'Medicamentos', 'Lembretes', 'Histórico'];
    final large =
        MediaQuery.textScalerOf(context).scale(20) > 26 ||
        MediaQuery.sizeOf(context).width < 360;
    return Scaffold(
      appBar: large
          ? null
          : AppBar(
              title: Text(
                widget.canManage ? 'Acompanhamento' : 'Meus medicamentos',
              ),
              toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                  .clamp(56, double.infinity),
            ),
      bottomNavigationBar: large
          ? null
          : NavigationBar(
              selectedIndex: section,
              onDestinationSelected: (value) => setState(() {
                section = value;
                page = 0;
              }),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.schedule),
                  label: 'Doses',
                ),
                NavigationDestination(
                  icon: Icon(Icons.medication_outlined),
                  label: 'Remédios',
                ),
                NavigationDestination(
                  icon: Icon(Icons.notifications_outlined),
                  label: 'Ajustes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history),
                  label: 'Histórico',
                ),
              ],
            ),
      body: SafeArea(
        child: cubit == null
            ? AccessibleScrollView(
                title: large ? 'Medicamentos' : null,
                showBack: large,
                child: Column(
                  children: [
                    Text(error ?? 'Carregando seus medicamentos…'),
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
                                    ? [
                                        'tomado',
                                        'ignorado',
                                      ].contains(d['status'])
                                    : ![
                                        'tomado',
                                        'ignorado',
                                      ].contains(d['status'])),
                          )
                          .toList() ??
                      [];
                  final current = page.clamp(
                    0,
                    visible.isEmpty ? 0 : (visible.length - 1) ~/ 10,
                  );
                  Widget button(String label, Future<void> Function() action) =>
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: FilledButton.tonal(
                          onPressed: acting ? null : () => run(action),
                          child: Text(label),
                        ),
                      );
                  return AccessibleScrollView(
                    title: large
                        ? (widget.canManage
                              ? 'Acompanhamento'
                              : 'Meus medicamentos')
                        : null,
                    showBack: large,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (large)
                          SectionNavigation(
                            labels: labels,
                            selected: section,
                            onSelected: (value) => setState(() {
                              section = value;
                              page = 0;
                            }),
                          ),
                        Text(
                          labels[section],
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (!state.online)
                          const StatusNotice(
                            'Sem atualização agora. Mostrando dados salvos no celular; registros pendentes ainda precisam ser enviados.',
                            warning: true,
                          ),
                        if (state.message != null) StatusNotice(state.message!),
                        if (error != null) StatusNotice(error!),
                        for (final op in state.operations.where(
                          (o) =>
                              o.elder == widget.elder &&
                              [
                                OperationStatus.pending,
                                OperationStatus.rejected,
                              ].contains(o.status),
                        ))
                          StatusNotice(
                            '${op.isStock
                                ? 'Estoque'
                                : op.data['action'] == 'tomado'
                                ? 'Tomada'
                                : op.data['action'] == 'adiado'
                                ? 'Adiamento'
                                : 'Dose não tomada'}: ${op.status == OperationStatus.pending ? 'salvo no celular, aguardando envio.' : 'não aceito. Confira em Minha conta > Sincronização.'}',
                            warning: op.status == OperationStatus.rejected,
                          ),
                        for (final op in state.operations.where(
                          (o) =>
                              o.elder == widget.elder &&
                              o.status == OperationStatus.rejected,
                        ))
                          button('Revisar registro não aceito', () async {
                            if (await confirmDialog(
                              'Marcar como revisado?',
                              'Esta ação não confirma a dose nem altera o estoque. Procure o responsável para resolver o registro.',
                            )) {
                              await cubit!.review(op.id);
                            }
                          }),
                        if (section == 1) ...[
                          if (widget.canManage)
                            FilledButton.icon(
                              onPressed: acting || !state.online
                                  ? null
                                  : () => run(() => edit()),
                              icon: const Icon(Icons.add),
                              label: const Text('Novo tratamento'),
                            ),
                          if (snapshot?.medications.isEmpty == true)
                            const StatusNotice(
                              'Nenhum medicamento cadastrado. Adicione um tratamento conforme a receita.',
                            ),
                          for (final med
                              in snapshot?.medications ??
                                  <Map<String, dynamic>>[])
                            ContentCard(
                              children: [
                                Text(
                                  '${med['nome_remedio']}',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  med['ativo'] == true
                                      ? 'Tratamento ativo'
                                      : 'Tratamento arquivado',
                                ),
                                Text('${med['dosagem']}'),
                                Text('${med['instrucoes_uso']}'),
                                const Divider(height: 24),
                                Text(
                                  'Disponível: ${quantity(med['estoque_milesimos'] as int)} ${med['unidade_estoque']}',
                                ),
                                Text(
                                  'Usa ${quantity(med['consumo_milesimos'] as int)} ${med['unidade_estoque']} por dose',
                                ),
                                if (med['estoque_baixo'] == true)
                                  const StatusNotice(
                                    'Estoque baixo. Providencie reposição.',
                                    warning: true,
                                  ),
                                if (widget.canManage && state.online) ...[
                                  button(
                                    'Adicionar ou retirar estoque',
                                    () => movement(med),
                                  ),
                                  button('Editar tratamento', () => edit(med)),
                                  if (med['ativo'] == true)
                                    TextButton(
                                      onPressed: acting
                                          ? null
                                          : () => run(() async {
                                              if (await confirmDialog(
                                                'Encerrar este tratamento?',
                                                'As próximas doses pendentes serão canceladas. O histórico será mantido.',
                                              )) {
                                                await widget.session.service
                                                    .call('archiveTreatment', {
                                                      'elder': widget.elder,
                                                      'medId': med['id'],
                                                      'expectedVersion':
                                                          med['versao'],
                                                    });
                                                await cubit!.refresh();
                                              }
                                            }),
                                      child: const Text('Encerrar tratamento'),
                                    ),
                                ],
                              ],
                            ),
                        ],
                        if (section == 0 || section == 3) ...[
                          Text(
                            section == 0
                                ? 'Escolha uma dose para ver os detalhes e registrar a tomada.'
                                : 'Consulte as doses já registradas.',
                          ),
                          if (visible.isEmpty)
                            StatusNotice(
                              section == 0
                                  ? 'Nenhuma dose pendente neste período.'
                                  : 'Nenhuma dose registrada neste período.',
                            ),
                          for (final dose
                              in visible.skip(current * 10).take(10))
                            ContentCard(
                              children: [
                                Text(
                                  friendlyDateTime(
                                    dose['horario_local'] as String?,
                                  ),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text('${dose['nome_remedio']}'),
                                Text('${dose['dosagem']}'),
                                StatusNotice(
                                  doseProgress(dose, state.operations),
                                ),
                                Semantics(
                                  label:
                                      'Ver dose de ${dose['nome_remedio']} em ${friendlyDateTime(dose['horario_local'] as String?)}',
                                  child: FilledButton(
                                    onPressed: acting
                                        ? null
                                        : () => run(() => openDose(dose)),
                                    child: const Text('Ver dose'),
                                  ),
                                ),
                              ],
                            ),
                          Text('Página ${current + 1}'),
                          if (current > 0)
                            button(
                              'Página anterior',
                              () async => setState(() => page = current - 1),
                            ),
                          if ((current + 1) * 10 < visible.length)
                            button(
                              'Próxima página',
                              () async => setState(() => page = current + 1),
                            ),
                        ],
                        if (section == 2) ...[
                          const Text(
                            'Permissões e apresentação dos lembretes neste celular.',
                          ),
                          if (snapshot != null)
                            Text(
                              'Última atualização: ${friendlyDateTime(snapshot.receivedAt.toLocal().toIso8601String())}',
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
                              await widget.session.alarms?.native
                                  .requestExact();
                              await widget.session.updateAlarms();
                              if (mounted) setState(() {});
                            }),
                            button(
                              'Preparar lembretes neste aparelho',
                              () async {
                                await widget.session.updateAlarms();
                                if (mounted) setState(() {});
                              },
                            ),
                            button(
                              'Ativar destaque na tela bloqueada',
                              () async {
                                await widget.session.alarms?.native
                                    .requestFullScreen();
                                await cubit!.local.write('alarm_settings', {
                                  'full_screen': true,
                                });
                                await widget.session.updateAlarms();
                                if (mounted) setState(() {});
                              },
                            ),
                            button('Usar apenas notificação padrão', () async {
                              await cubit!.local.write('alarm_settings', {
                                'full_screen': false,
                              });
                              await widget.session.updateAlarms();
                              if (mounted) setState(() {});
                            }),
                          ],
                        ],
                        button('Atualizar informações', cubit!.refresh),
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
}
