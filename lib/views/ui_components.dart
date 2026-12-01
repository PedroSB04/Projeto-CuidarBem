import 'package:material_ui/material_ui.dart';

import 'accessible_scroll_view.dart';

bool needsReadableHeading(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(20) > 26 ||
    MediaQuery.sizeOf(context).width < 360;

class TaskPage extends StatelessWidget {
  const TaskPage({required this.title, required this.children, super.key});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar:
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
            needsReadableHeading(context)
        ? null
        : AppBar(
            title: Text(title),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                .clamp(56, double.infinity),
          ),
    body: SafeArea(
      child: AccessibleScrollView(
        title: needsReadableHeading(context) ? title : null,
        showBack:
            needsReadableHeading(context) ||
            MediaQuery.viewInsetsOf(context).bottom > 0,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

class ContentCard extends StatelessWidget {
  const ContentCard({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class StatusNotice extends StatelessWidget {
  const StatusNotice(this.message, {this.warning = false, super.key});
  final String message;
  final bool warning;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warning
            ? const Color(0xffffefc2)
            : Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: warning
              ? const Color(0xff4b3300)
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
  );
}

String doseStatus(String? status) => switch (status) {
  'tomado' => 'Tomada confirmada',
  'ignorado' => 'Não tomada',
  'adiado' => 'Lembrete adiado',
  'atrasado' => 'Sem confirmação no prazo',
  _ => 'Aguardando confirmação',
};

String friendlyDateTime(String? value) {
  if (value == null) return 'Horário indisponível';
  // horario_local é uma data civil no fuso do tratamento; não converter para o do aparelho.
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}:\d{2})')
      .firstMatch(value);
  return match == null
      ? value
      : '${match[3]}/${match[2]}/${match[1]} às ${match[4]}';
}
