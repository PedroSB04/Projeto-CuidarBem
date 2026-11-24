import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'probe_cubit.dart';
import 'probe_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ProbeApp(services: NativeProbeServices()));
}

class ProbeApp extends StatelessWidget {
  const ProbeApp({required this.services, super.key});
  final ProbeServices services;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ProbeCubit(services)..initialize(),
    child: MaterialApp(
      title: 'CuidarBem — diagnóstico',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF004D40)),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 20),
          bodyMedium: TextStyle(fontSize: 20),
          bodySmall: TextStyle(fontSize: 20),
          titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          titleMedium: TextStyle(fontSize: 22),
          titleSmall: TextStyle(fontSize: 20),
          labelLarge: TextStyle(fontSize: 20),
          labelMedium: TextStyle(fontSize: 20),
          labelSmall: TextStyle(fontSize: 20),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          helperMaxLines: 4,
          errorMaxLines: 4,
          border: OutlineInputBorder(),
        ),
      ),
      home: const ProbeScreen(),
    ),
  );
}

class ProbeScreen extends StatefulWidget {
  const ProbeScreen({super.key});
  @override
  State<ProbeScreen> createState() => _ProbeScreenState();
}

class _ProbeScreenState extends State<ProbeScreen> with WidgetsBindingObserver {
  final _phone = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<ProbeCubit>();
    if (state == AppLifecycleState.resumed) unawaited(cubit.refresh());
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(cubit.suspendAudio());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phone.dispose();
    super.dispose();
  }

  String _yesNo(bool value) => value ? 'autorizado' : 'não autorizado';

  @override
  Widget build(BuildContext context) => BlocBuilder<ProbeCubit, ProbeState>(
    builder: (context, state) {
      final cubit = context.read<ProbeCubit>();
      final enabled = state.ready && !state.busy;
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey(state.page),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'CuidarBem: diagnóstico',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Etapa 1. Teste técnico local. Este ainda não é o aplicativo de acompanhamento.',
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          state.message,
                          key: const Key('probe-message'),
                        ),
                      ),
                      if (!state.ready && !state.busy)
                        ProbeButton(
                          label: 'Tentar inicializar novamente',
                          onPressed: cubit.initialize,
                        ),
                      const SizedBox(height: 20),
                      if (state.capabilities case final caps?) ...[
                        Text(
                          'Sistema: ${caps.platform}. Fuso: ${caps.timeZone}.',
                        ),
                        Text('Notificações: ${_yesNo(caps.notifications)}.'),
                        if (caps.platform == 'Android') ...[
                          Text('Alarme exato: ${_yesNo(caps.exactAlarms)}.'),
                          Text('Tela cheia: ${_yesNo(caps.fullScreen)}.'),
                        ],
                      ],
                      const SizedBox(height: 20),
                      if (state.page == 0) ...[
                        Text(
                          '1 de 3: alarmes',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        ProbeButton(
                          label: 'Autorizar notificações',
                          onPressed: enabled
                              ? () => cubit.authorize('notifications')
                              : null,
                        ),
                        ProbeButton(
                          label: 'Autorizar alarme exato',
                          onPressed: enabled
                              ? () => cubit.authorize('exact')
                              : null,
                        ),
                        ProbeButton(
                          label: 'Autorizar tela cheia',
                          onPressed: enabled
                              ? () => cubit.authorize('fullScreen')
                              : null,
                        ),
                        ProbeButton(
                          label: 'Agendar teste em 1 minuto',
                          onPressed: enabled ? cubit.schedule : null,
                        ),
                        if (state.scheduledAt case final scheduled?)
                          Text(
                            'Previsto: ${scheduled.toLocal()}. O sistema executará o lembrete dentro das permissões concedidas.',
                          ),
                        if (state.alarmOpened)
                          const Text(
                            'Alarme de teste aberto. Não há confirmação de medicamento neste diagnóstico.',
                          ),
                        ProbeButton(
                          label: 'Lembrar teste em 15 minutos',
                          onPressed:
                              enabled &&
                                  (state.scheduledAt != null ||
                                      state.alarmOpened)
                              ? () => cubit.schedule(snooze: true)
                              : null,
                        ),
                        ProbeButton(
                          label: 'Silenciar e cancelar teste',
                          onPressed: enabled ? cubit.cancel : null,
                        ),
                      ],
                      if (state.page == 1) ...[
                        Text(
                          '2 de 3: voz e som',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Text(
                          'A voz usa um recurso pt-BR offline instalado. Não comprova fala automática com o aplicativo encerrado.',
                        ),
                        ProbeButton(
                          label: 'Testar voz em português',
                          onPressed: enabled ? cubit.voice : null,
                        ),
                        ProbeButton(
                          label: 'Testar sinal sonoro',
                          onPressed: enabled ? cubit.sound : null,
                        ),
                        ProbeButton(
                          label: 'Parar voz e som',
                          onPressed: enabled ? cubit.stopAudio : null,
                        ),
                      ],
                      if (state.page == 2) ...[
                        Text(
                          '3 de 3: SOS',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Text(
                          'Use somente número de teste autorizado, com DDD. No iOS, o sistema solicita confirmação. Nenhum número é salvo.',
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('test-phone'),
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          maxLength: 16,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[+0-9]'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Número de teste',
                            counterStyle: TextStyle(fontSize: 20),
                          ),
                        ),
                        ProbeButton(
                          label: 'Abrir discador de teste',
                          onPressed: enabled
                              ? () => cubit.call(_phone.text, direct: false)
                              : null,
                        ),
                        ProbeButton(
                          label: 'Solicitar chamada direta de teste',
                          danger: true,
                          onPressed: enabled
                              ? () => cubit.call(_phone.text, direct: true)
                              : null,
                        ),
                        ProbeButton(
                          label: 'Parar sinal sonoro',
                          onPressed: enabled ? cubit.stopAudio : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              ProbeNavigation(
                previous: enabled && state.page > 0
                    ? () => cubit.navigate(-1)
                    : null,
                next: enabled && state.page < 2
                    ? () => cubit.navigate(1)
                    : null,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class ProbeNavigation extends StatelessWidget {
  const ProbeNavigation({
    required this.previous,
    required this.next,
    super.key,
  });
  final VoidCallback? previous;
  final VoidCallback? next;
  @override
  Widget build(BuildContext context) {
    final previousButton = ProbeButton(label: 'Anterior', onPressed: previous);
    final nextButton = ProbeButton(label: 'Próxima', onPressed: next);
    final largeText = MediaQuery.textScalerOf(context).scale(20) > 40;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: largeText
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [previousButton, nextButton],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: previousButton),
                const SizedBox(width: 12),
                Expanded(child: nextButton),
              ],
            ),
    );
  }
}

class ProbeButton extends StatelessWidget {
  const ProbeButton({
    required this.label,
    required this.onPressed,
    this.danger = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool danger;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(56, 56),
        padding: const EdgeInsets.all(16),
        backgroundColor: danger
            ? const Color(0xFF8E0000)
            : const Color(0xFF004D40),
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 20),
      ),
      onPressed: onPressed,
      child: Semantics(
        label: label,
        child: ExcludeSemantics(
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    ),
  );
}
