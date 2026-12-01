import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../application/clinical_cubit.dart';
import '../models/clinical_models.dart';
import '../application/session_cubit.dart';
import 'dose_confirmation_screen.dart';
import 'ui_components.dart';

String doseProgress(Map<String, dynamic> dose, List<DoseOperation> operations) {
  final relevant = operations.where((o) => !o.isStock && o.dose == dose['id']);
  if (relevant.any((o) => o.status == OperationStatus.rejected)) {
    return 'Registro não aceito. Revise em Sincronização.';
  }
  final pending = relevant
      .where((o) => o.status == OperationStatus.pending)
      .toList();
  if (pending.isNotEmpty) {
    if (pending.any((o) => o.data['action'] == 'tomado')) {
      return 'Tomada salva no celular • aguardando envio';
    }
    if (pending.any((o) => o.data['action'] == 'ignorado')) {
      return 'Não tomada • aguardando envio';
    }
    return 'Adiamento salvo no celular • aguardando envio';
  }
  if (!['tomado', 'ignorado'].contains(dose['status']) &&
      relevant.any(
        (o) =>
            o.status == OperationStatus.processed &&
            ['tomado', 'ignorado'].contains(o.data['action']),
      )) {
    return 'Registro recebido • atualizando estado da dose';
  }
  return doseStatus(dose['status'] as String?);
}

bool hasLocalFinal(Map<String, dynamic> dose, List<DoseOperation> operations) =>
    operations.any(
      (o) =>
          !o.isStock &&
          o.dose == dose['id'] &&
          ['tomado', 'ignorado'].contains(o.data['action']) &&
          [
            OperationStatus.pending,
            OperationStatus.processed,
            OperationStatus.rejected,
          ].contains(o.status),
    );

class DoseDetailsScreen extends StatefulWidget {
  const DoseDetailsScreen({required this.cubit, required this.id, super.key});
  final ClinicalCubit cubit;
  final String id;
  @override
  State<DoseDetailsScreen> createState() => _DoseDetailsScreenState();
}

class _DoseDetailsScreenState extends State<DoseDetailsScreen> {
  bool busy = false;
  String? message;
  StreamSubscription<dynamic>? account;
  @override
  void initState() {
    super.initState();
    account = widget.cubit.service.auth.authStateChanges().listen((user) {
      if (mounted && user?.uid != widget.cubit.actor) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    unawaited(account?.cancel());
    super.dispose();
  }

  Future<void> record(Map<String, dynamic> dose, bool taken) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final reason = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              DoseConfirmationScreen(dose: dose, taken: taken, caregiver: true),
        ),
      );
      if (reason == null) return;
      await widget.cubit.confirm(
        widget.id,
        taken ? 'tomado' : 'ignorado',
        reason,
      );
      if (mounted) {
        setState(
          () => message = 'Registro salvo neste celular. O estado abaixo mostra a confirmação do servidor.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => message = e is SafeFailure ? e.message : 'Não foi possível registrar. Atualize e confira a dose antes de repetir.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ClinicalCubit, ClinicalState>(
        bloc: widget.cubit,
        builder: (context, state) {
          final dose = state.snapshot?.doses
              .where((d) => d['id'] == widget.id)
              .firstOrNull;
          final finished =
              dose == null ||
              dose['cancelado'] == true ||
              ['tomado', 'ignorado'].contains(dose['status']);
          return TaskPage(
            title: 'Detalhes da dose',
            children: [
              if (dose != null)
                ContentCard(
                  children: [
                    Text(
                      '${dose['nome_remedio']}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text('${dose['dosagem']}'),
                    Text('${dose['instrucoes_uso']}'),
                    Text(friendlyDateTime(dose['horario_local'] as String?)),
                    Text('Região: ${dose['fuso']}'),
                    StatusNotice(doseProgress(dose, state.operations)),
                    if ((dose['falta_estoque_milesimos'] as int? ?? 0) > 0)
                      const StatusNotice(
                        'Tomada registrada com falta de estoque. Confira a quantidade com o responsável.',
                        warning: true,
                      ),
                  ],
                ),
              if (!finished && !hasLocalFinal(dose, state.operations)) ...[
                FilledButton(
                  onPressed: busy ? null : () => record(dose, true),
                  child: const Text('Confirmar que tomou'),
                ),
                TextButton(
                  onPressed: busy ? null : () => record(dose, false),
                  child: const Text('Registrar que não tomou'),
                ),
              ] else
                const Text(
                  'Nenhum novo registro é necessário nesta tela. Confira o estado da dose e eventuais pendências.',
                ),
              if (message != null) StatusNotice(message!),
              FilledButton.tonal(
                onPressed: busy ? null : widget.cubit.refresh,
                child: const Text('Atualizar estado'),
              ),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Voltar às doses'),
              ),
            ],
          );
        },
      );
}
