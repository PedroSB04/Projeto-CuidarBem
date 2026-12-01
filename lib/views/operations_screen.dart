import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../application/dose_sync.dart';
import '../models/clinical_models.dart';
import '../services/clinical_service.dart';
import '../services/clinical_store.dart';
import 'accessible_scroll_view.dart';
import 'ui_components.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({
    required this.session,
    required this.actor,
    super.key,
  });
  final ClinicalSession session;
  final String actor;
  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  ClinicalStore? local;
  List<DoseOperation> operations = [];
  Map<String, String> descriptions = {};
  bool busy = false;
  String? message;
  StreamSubscription<void>? account;
  int page = 0;
  @override
  void initState() {
    super.initState();
    account = widget.session.service.auth.authStateChanges().map((_) {}).listen(
      (_) {
        if (mounted && widget.session.service.currentActor != widget.actor) {
          Navigator.pop(context);
        }
      },
    );
    load();
  }

  @override
  void dispose() {
    unawaited(account?.cancel());
    super.dispose();
  }

  Future<void> load({bool sync = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      local ??= await widget.session.store(widget.actor);
      if (sync) {
        await DoseSync(widget.actor, local!, widget.session.service).sync();
      }
      final values = await local!.operations();
      final details = <String, String>{};
      for (final elder in values.map((op) => op.elder).toSet()) {
        final cache = await local!.read('elder:$elder');
        if (cache == null) continue;
        final snapshot = ClinicalSnapshot.fromMap(cache);
        for (final op in values.where((op) => op.elder == elder)) {
          if (op.isStock) {
            final med = snapshot.medications
                .where((m) => m['id'] == op.data['medId'])
                .firstOrNull;
            if (med != null) {
              details[op.id] =
                  '${med['nome_remedio']} • ${quantity(op.data['delta'] as int)} ${med['unidade_estoque']}';
            }
          } else {
            final dose = snapshot.doses
                .where((d) => d['id'] == op.dose)
                .firstOrNull;
            if (dose != null) {
              details[op.id] =
                  '${dose['nome_remedio']} • ${friendlyDateTime(dose['horario_local'] as String?)}';
            }
          }
        }
      }
      if (mounted) {
        setState(() {
          operations = values.reversed.toList();
          descriptions = details;
          message = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Não foi possível abrir ou sincronizar as ações. Elas foram preservadas.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(DoseOperation op) async {
    await local!.mark(op.id, OperationStatus.reviewed);
    await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: needsReadableHeading(context)
        ? null
        : AppBar(
            title: const Text('Sincronização'),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                .clamp(56, double.infinity),
          ),
    body: SafeArea(
      child: AccessibleScrollView(
        title: needsReadableHeading(context) ? 'Sincronização' : null,
        showBack: needsReadableHeading(context),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Confira o que já foi enviado e o que precisa de atenção. Registros aguardando envio ficam salvos neste celular.',
            ),
            FilledButton(
              onPressed: busy ? null : () => load(sync: true),
              child: Text(busy ? 'Aguarde…' : 'Enviar registros pendentes'),
            ),
            if (message != null)
              Semantics(liveRegion: true, child: Text(message!)),
            if (operations.isEmpty) const Text('Nenhuma ação neste aparelho.'),
            for (final op in operations.skip(page * 10).take(10)) ...[
              if (descriptions[op.id] != null)
                Text(
                  descriptions[op.id]!,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              Text(
                '${op.isStock
                    ? 'Movimentação de estoque'
                    : op.data['action'] == 'tomado'
                    ? 'Tomada'
                    : op.data['action'] == 'adiado'
                    ? 'Adiamento'
                    : 'Dose não tomada'} — ${switch (op.status) {
                  OperationStatus.pending => 'Aguardando envio',
                  OperationStatus.processed => 'Confirmado pelo servidor',
                  OperationStatus.rejected => 'Não aceito • precisa de revisão',
                  OperationStatus.reviewed => 'Revisado • não aplicado',
                }}',
              ),
              if (!op.isStock)
                Text(
                  'Registrado em: ${friendlyDateTime(DateTime.tryParse(op.data['declaredAt'] as String? ?? '')?.toLocal().toIso8601String())}',
                ),
              if (op.status == OperationStatus.rejected)
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              scrollable: true,
                              title: const Text('Marcar como revisado?'),
                              content: const Text(
                                'O registro não foi aplicado. Marcar como revisado não confirma a dose nem altera o estoque. Informe o responsável.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Voltar'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Marcar como revisado'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) await review(op);
                        },
                  child: const Text('Revisar registro'),
                ),
              const Divider(),
            ],
            if (page > 0)
              FilledButton(
                onPressed: () => setState(() => page--),
                child: const Text('Página anterior'),
              ),
            if ((page + 1) * 10 < operations.length)
              FilledButton(
                onPressed: () => setState(() => page++),
                child: const Text('Próxima página'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    ),
  );
}
