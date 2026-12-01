import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/emergency_cubit.dart';
import '../../application/dose_sync.dart';
import '../ui_components.dart';

class SosCard extends StatelessWidget {
  const SosCard({
    required this.controller,
    required this.onSettings,
    super.key,
  });
  final EmergencyCubit controller;
  final VoidCallback onSettings;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<EmergencyCubit, EmergencyState>(
        bloc: controller,
        builder: (context, state) => ContentCard(
          children: [
            Semantics(
              header: true,
              child: Text(
                'Pedir ajuda',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            if (state.contact?.active == true) ...[
              Text('Contato principal: ${state.contact!.name}'),
              Text(state.contact!.number!),
              if (!state.online)
                const StatusNotice(
                  'Contato guardado neste celular; pode estar desatualizado.',
                  warning: true,
                ),
            ] else
              const Text(
                'Peça a um cuidador vinculado para configurar o contato SOS.',
              ),
            Semantics(
              container: true,
              button: true,
              excludeSemantics: true,
              enabled: !state.busy && state.contact?.active == true,
              onTap: state.busy || state.contact?.active != true
                  ? null
                  : () => controller.trigger(),
              label: state.contact?.active == true
                  ? 'SOS: solicitar ligação para ${state.contact!.name}'
                  : 'SOS indisponível: contato não configurado',
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff9b1414),
                  foregroundColor: Colors.white,
                ),
                onPressed: state.busy || state.contact?.active != true
                    ? null
                    : () => controller.trigger(),
                child: const ExcludeSemantics(
                  child: Text('SOS — ligar para o contato'),
                ),
              ),
            ),
            const Text(
              'Com permissão, solicita chamada direta. Caso contrário, abre o discador para confirmar.',
            ),
            if (state.message != null) StatusNotice(state.message!),
            OutlinedButton(
              onPressed: state.busy || state.contact?.active != true
                  ? null
                  : () => controller.trigger(dialOnly: true),
              child: const Text('Abrir discador'),
            ),
            TextButton(
              onPressed: state.busy ? null : onSettings,
              child: const Text('Contato e opções do SOS'),
            ),
          ],
        ),
      );
}

class SosScreen extends StatefulWidget {
  const SosScreen({
    required this.controller,
    required this.canManage,
    this.ownsController = false,
    this.onClosing,
    super.key,
  });
  final EmergencyCubit controller;
  final bool canManage, ownsController;
  final void Function(Future<void>)? onClosing;
  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> with WidgetsBindingObserver {
  final number = TextEditingController();
  String? message;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.ownsController) unawaited(widget.controller.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.foreground = state == AppLifecycleState.resumed;
    if (state != AppLifecycleState.resumed) {
      unawaited(widget.controller.stopSignal());
    } else {
      unawaited(widget.controller.refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    number.dispose();
    if (widget.ownsController) {
      final closing = widget.controller.close();
      widget.onClosing?.call(closing);
      unawaited(closing);
    }
    super.dispose();
  }

  Future<void> configure({bool clear = false}) async {
    if (widget.controller.state.busy) return;
    setState(() => message = null);
    try {
      await widget.controller.configure(number: number.text, clear: clear);
    } on FormatException catch (e) {
      if (mounted) setState(() => message = e.message);
    } on ClinicalFailure catch (e) {
      if (mounted) {
        setState(
          () => message = switch (e.code) {
            'permission-denied' => 'Você não tem autorização para alterar este contato. Confira o vínculo.',
            'failed-precondition' =>
              'O contato foi alterado. Atualize antes de tentar novamente.',
            _ => 'Sem confirmação do servidor. Atualize o contato antes de repetir.',
          },
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message =
              'Não foi possível confirmar a alteração. Confira a conexão.',
        );
      }
    }
  }

  Future<void> remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: const Text('Remover contato SOS?'),
        content: const Text(
          'O botão SOS ficará sem contato quando o celular sincronizar. Nenhuma ligação será feita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Manter contato'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Remover contato'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await configure(clear: true);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<EmergencyCubit, EmergencyState>(
        bloc: widget.controller,
        builder: (context, state) => TaskPage(
          title: 'Contato e opções do SOS',
          children: [
            if (state.contact?.active == true)
              ContentCard(
                children: [
                  Text('Contato principal: ${state.contact!.name}'),
                  Text(state.contact!.number!),
                ],
              ),
            StatusNotice(
              state.online ? 'Configuração conferida com o servidor.' : 'Sem atualização confirmada. O contato guardado pode estar desatualizado.',
              warning: !state.online,
            ),
            if (widget.canManage) ...[
              const Text(
                'Ao salvar, você será o contato principal deste idoso. Informe o telefone pelo qual poderá receber a ligação. O aplicativo não confirma a titularidade nem a disponibilidade da linha.',
              ),
              const Text('Seu telefone com DDD'),
              Semantics(
                label: 'Seu telefone com DDD',
                child: TextField(
                  controller: number,
                  enabled: !state.busy,
                  keyboardType: TextInputType.phone,
                  maxLength: 40,
                  decoration: const InputDecoration(hintText: 'DDD e número'),
                ),
              ),
              FilledButton(
                onPressed: state.busy ? null : () => configure(),
                child: const Text('Salvar meu telefone como contato SOS'),
              ),
            ] else ...[
              const Text(
                'Para cadastrar ou trocar o telefone, peça ao cuidador vinculado que configure o contato no próprio aplicativo.',
              ),
              OutlinedButton(
                onPressed: state.busy
                    ? null
                    : () => widget.controller.requestPermission(),
                child: const Text('Permitir chamada direta no Android'),
              ),
              const Text(
                'Essa opção solicita apenas a permissão. Não faz uma ligação. Sem autorização, use o discador.',
              ),
              OutlinedButton(
                onPressed: state.busy
                    ? null
                    : () => widget.controller.signalOnly(),
                child: const Text('Ouvir sinal local — sem ligação'),
              ),
              OutlinedButton(
                onPressed: () => widget.controller.stopSignal(),
                child: const Text('Parar sinal local'),
              ),
              const Text(
                'O sinal respeita leitura de tela, áudio ocupado e volume do aparelho. Uma solicitação de telefonia não comprova atendimento.',
              ),
            ],
            if (message != null) StatusNotice(message!, warning: true),
            if (state.message != null) StatusNotice(state.message!),
            OutlinedButton(
              onPressed: state.busy ? null : () => widget.controller.refresh(),
              child: const Text('Atualizar contato'),
            ),
            if (state.contact?.active == true)
              TextButton(
                onPressed: state.busy ? null : remove,
                child: const Text('Remover contato SOS'),
              ),
          ],
        ),
      );
}
