import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../application/dose_sync.dart';
import '../models/clinical_models.dart';
import '../services/clinical_service.dart';
import '../services/clinical_store.dart';
import 'accessible_scroll_view.dart';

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
      if (mounted) {
        setState(() {
          operations = values.reversed.toList();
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
    appBar: AppBar(
      title: const Text('Ações deste aparelho'),
      toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5).clamp(
        56,
        double.infinity,
      ),
    ),
    body: SafeArea(
      child: AccessibleScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pendente: salva aqui, sem confirmação do servidor. Rejeitada: não aplicada; informe o responsável. Reconhecer uma rejeição não confirma a dose nem altera o estoque.',
            ),
            FilledButton(
              onPressed: busy ? null : () => load(sync: true),
              child: Text(busy ? 'Aguarde…' : 'Sincronizar ações'),
            ),
            if (message != null)
              Semantics(liveRegion: true, child: Text(message!)),
            if (operations.isEmpty) const Text('Nenhuma ação neste aparelho.'),
            for (final op in operations.skip(page * 10).take(10)) ...[
              Text(
                '${op.isStock
                    ? 'Movimentação de estoque'
                    : op.data['action'] == 'tomado'
                    ? 'Tomada'
                    : op.data['action'] == 'adiado'
                    ? 'Adiamento'
                    : 'Dose não tomada'} — ${switch (op.status) {
                  OperationStatus.pending => 'Pendente',
                  OperationStatus.processed => 'Recebida pelo servidor',
                  OperationStatus.rejected => 'Rejeitada; não aplicada',
                  OperationStatus.reviewed => 'Rejeição reconhecida; não aplicada',
                }}',
              ),
              if (!op.isStock) Text('Registro local: ${op.data['declaredAt']}'),
              if (op.status == OperationStatus.rejected)
                FilledButton(
                  onPressed: busy ? null : () => review(op),
                  child: const Text(
                    'Reconhecer rejeição e procurar responsável',
                  ),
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
