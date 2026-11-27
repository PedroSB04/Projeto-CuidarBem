import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../application/bootstrap_cubit.dart';

class CuidarBemApp extends StatelessWidget {
  const CuidarBemApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CuidarBem',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff005047)),
      textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 20)),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(56, 56),
          textStyle: const TextStyle(fontSize: 20),
        ),
      ),
    ),
    home: Scaffold(
      appBar: AppBar(title: const Text('CuidarBem')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: BlocBuilder<BootstrapCubit, BootstrapStatus>(
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(switch (state) {
                  BootstrapStatus.missingConfiguration =>
                    'Configuração necessária',
                  BootstrapStatus.starting => 'Preparando o aplicativo',
                  BootstrapStatus.ready => 'Inicialização concluída',
                  BootstrapStatus.failed => 'Não foi possível iniciar',
                }, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 24),
                Text(switch (state) {
                  BootstrapStatus.missingConfiguration => 'O CuidarBem ainda precisa da configuração do serviço para funcionar. Nenhum dado de saúde foi carregado.',
                  BootstrapStatus.starting => 'Aguarde um momento.',
                  BootstrapStatus.ready => 'A base do CuidarBem está preparada. Cadastro e acompanhamento de saúde serão disponibilizados nas próximas etapas.',
                  BootstrapStatus.failed => 'Tente novamente. Se o problema continuar, solicite a revisão da configuração do aplicativo.',
                }),
                if (state == BootstrapStatus.failed) ...[
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => context.read<BootstrapCubit>().start(),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
