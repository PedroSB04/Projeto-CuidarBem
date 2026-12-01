import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/appointment_cubit.dart';
import '../../application/appointment_plan.dart';
import '../../application/dose_sync.dart';
import '../../models/consulta_model.dart';
import '../../services/appointment_service.dart';
import '../../services/appointment_alarm_coordinator.dart';
import '../../services/clinical_store.dart';
import '../../services/firestore_service.dart';
import '../appointment_form.dart';
import '../ui_components.dart';

class AgendaConsultas extends StatefulWidget {
  const AgendaConsultas({
    required this.repository,
    required this.actor,
    required this.elder,
    required this.canManage,
    required this.store,
    this.alarms,
    this.focusId,
    this.onClosing,
    super.key,
  });
  final AppointmentRepository repository;
  final String actor, elder;
  final bool canManage;
  final ClinicalStore store;
  final AppointmentAlarmCoordinator? alarms;
  final String? focusId;
  final void Function(Future<void>)? onClosing;
  @override
  State<AgendaConsultas> createState() => _AgendaConsultasState();
}

class _AgendaConsultasState extends State<AgendaConsultas>
    with WidgetsBindingObserver {
  late final AppointmentCubit cubit;
  StreamSubscription<void>? identity;
  bool busy = false, history = false;
  String? message;
  final cancelIds = <String, String>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cubit = AppointmentCubit(
      widget.actor,
      widget.elder,
      widget.store,
      widget.repository,
      alarms: widget.alarms,
    );
    unawaited(cubit.start());
    identity = widget.repository.identityChanges.listen((_) {
      if (widget.repository.currentActor != widget.actor && mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(cubit.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(identity?.cancel());
    final closing = cubit.close();
    widget.onClosing?.call(closing);
    unawaited(closing);
    super.dispose();
  }

  Future<void> edit([ConsultaModel? appointment]) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AppointmentForm(
          repository: widget.repository,
          actor: widget.actor,
          elder: widget.elder,
          appointment: appointment,
        ),
      ),
    );
    await cubit.refresh();
  }

  Future<void> cancel(ConsultaModel a) async {
    if (busy) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: const Text('Cancelar compromisso?'),
        content: Text(
          '${a.description}\n${friendlyDateTime(a.wallTime)}\nO histórico será preservado. Os lembretes serão retirados quando o celular do idoso sincronizar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Manter compromisso'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirmar cancelamento'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted || busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await widget.repository.cancel({
        'elder': widget.elder,
        'appointmentId': a.id,
        'expectedVersion': a.version,
        'opId': cancelIds.putIfAbsent('${a.id}:${a.version}', operationId),
        'originActor': widget.actor,
      });
      await cubit.refresh();
      if (mounted) {
        setState(() => message = 'Cancelamento confirmado pelo servidor.');
      }
    } on ClinicalFailure catch (e) {
      if (mounted) setState(() => message = appointmentFailure(e.code));
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Não foi possível confirmar o cancelamento. Atualize antes de repetir.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<AppointmentCubit, AppointmentState>(
    bloc: cubit,
    builder: (context, state) {
      final now = DateTime.now().toUtc();
      final items = state.items
          .where(
            (a) => history
                ? (a.canceled || !a.at.isAfter(now))
                : (!a.canceled && a.at.isAfter(now)),
          )
          .toList();
      if (widget.focusId != null) {
        items.sort(
          (a, b) => a.id == widget.focusId
              ? -1
              : b.id == widget.focusId
              ? 1
              : a.at.compareTo(b.at),
        );
      }
      return TaskPage(
        title: widget.canManage
            ? 'Agenda de consultas e exames'
            : 'Minha agenda',
        children: [
          const Text('Consultas e exames'),
          if (widget.canManage)
            FilledButton(
              onPressed: busy ? null : () => edit(),
              child: const Text('Novo compromisso'),
            ),
          OutlinedButton(
            onPressed: busy ? null : () => cubit.refresh(),
            child: const Text('Atualizar agenda'),
          ),
          TextButton(
            onPressed: () => setState(() => history = !history),
            child: Text(
              history
                  ? 'Ver próximos compromissos'
                  : 'Ver histórico e cancelados',
            ),
          ),
          StatusNotice(
            state.online ? 'Agenda conferida com o servidor.' : 'Sem confirmação de atualização: confira conexão e servidor local.',
            warning: !state.online,
          ),
          if (state.message != null)
            StatusNotice(state.message!, warning: !state.online),
          if (message != null) StatusNotice(message!),
          if (widget.actor == widget.elder && widget.alarms != null) ...[
            StatusNotice(widget.alarms!.status),
            OutlinedButton(
              onPressed: () async {
                await widget.alarms!.native.requestNotifications();
                await cubit.refresh();
              },
              child: const Text('Permitir notificações da agenda'),
            ),
            OutlinedButton(
              onPressed: () async {
                await widget.alarms!.native.requestExact();
                await cubit.refresh();
              },
              child: const Text('Configurar precisão dos lembretes'),
            ),
          ],
          if (widget.canManage)
            const Text(
              'O idoso precisa abrir o aplicativo com conexão para receber alterações nos lembretes. Sem sincronizar, avisos anteriores podem permanecer no aparelho.',
            ),
          if (items.isEmpty)
            Text(
              history
                  ? 'Nenhum compromisso no histórico.'
                  : 'Nenhum compromisso futuro nesta lista.',
            ),
          for (final a in items)
            ContentCard(
              children: [
                Text(
                  a.description,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  '${a.type == 'exame' ? 'Exame' : 'Consulta'} • ${a.canceled
                      ? 'Cancelado'
                      : a.at.isAfter(now)
                      ? 'Agendado'
                      : 'Data passada'}',
                ),
                Text(friendlyDateTime(a.wallTime)),
                Text('Região: ${a.zone}'),
                Text('Local: ${a.place}'),
                if (a.specialty.isNotEmpty)
                  Text('Especialidade: ${a.specialty}'),
                if (a.fasting)
                  StatusNotice(
                    'Preparo com jejum informado pelo responsável.\n${a.instructions}\nInício: ${friendlyDateTime(civilTime(appointmentWall(a.fastingStart!, a.zone)))}',
                    warning: true,
                  ),
                if (a.fasting && a.fastingReminders.isNotEmpty)
                  Text(
                    'Avisos de preparo: ${a.fastingReminders.map((t) => friendlyDateTime(civilTime(appointmentWall(t, a.zone)))).join('; ')}',
                  ),
                if (widget.canManage && !a.canceled && a.at.isAfter(now)) ...[
                  OutlinedButton(
                    onPressed: busy ? null : () => edit(a),
                    child: const Text('Editar compromisso'),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => cancel(a),
                    child: const Text('Cancelar compromisso'),
                  ),
                ],
              ],
            ),
        ],
      );
    },
  );
}
