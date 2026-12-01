import 'package:material_ui/material_ui.dart';

import '../../models/care_summary.dart';
import '../../services/fcm_service.dart';
import '../../services/firebase_environment.dart';
import '../ui_components.dart';

class CareOverviewCard extends StatefulWidget {
  const CareOverviewCard({required this.stream, super.key});
  final Stream<CareSummary> stream;
  @override
  State<CareOverviewCard> createState() => _CareOverviewCardState();
}

class _CareOverviewCardState extends State<CareOverviewCard> {
  @override
  Widget build(BuildContext context) => StreamBuilder<CareSummary>(
    stream: widget.stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const StatusNotice(
          'Não foi possível atualizar o resumo. Abra o acompanhamento para conferir o acesso e a conexão.',
          warning: true,
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Text('Aguardando resumo do servidor…');
      }
      final summary = snapshot.data;
      if (summary == null) return const Text('Aguardando resumo do servidor…');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusNotice(
            '${summary.alerts} aviso(s) de atraso • ${summary.lowStock} medicamento(s) com estoque baixo',
            warning: summary.alerts > 0 || summary.lowStock > 0,
          ),
          Text(
            summary.adherence == null
                ? 'Sem doses para calcular a adesão.'
                : '${summary.taken} de ${summary.total} doses confirmadas (${summary.adherence!.toStringAsFixed(1).replaceAll('.', ',')}%)',
          ),
          const Text(
            'Últimas 168 horas, até agora. Doses canceladas e futuras não entram no cálculo.',
          ),
          Text(
            '${summary.onTime} recebidas no prazo • ${summary.lateTaken} após o prazo',
          ),
          if (summary.unknownTime > 0)
            Text(
              '${summary.unknownTime} confirmadas sem horário de recebimento disponível',
            ),
          Text(
            '${summary.ignored} não tomadas • ${summary.waiting} sem confirmação',
          ),
          const Text(
            'O prazo considera o recebimento pelo servidor. Uma tomada offline pode chegar depois do horário.',
          ),
        ],
      );
    },
  );
}

class PushSettingsCard extends StatelessWidget {
  const PushSettingsCard({required this.service, super.key});
  final FcmService service;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) => ContentCard(
      children: [
        Text(
          'Avisos no celular',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        StatusNotice(service.status),
        FilledButton.tonal(
          onPressed: useFirebaseEmulators || service.busy
              ? null
              : service.enable,
          child: const Text('Ativar avisos neste celular'),
        ),
        TextButton(
          onPressed: useFirebaseEmulators || service.busy
              ? null
              : () async {
                  try {
                    await service.disable();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Não foi possível desativar. Confira a conexão e tente novamente.',
                          ),
                        ),
                      );
                    }
                  }
                },
          child: const Text('Desativar avisos'),
        ),
      ],
    ),
  );
}
