import 'package:material_ui/material_ui.dart';

import 'ui_components.dart';

const treatmentRegions = {
  'America/Sao_Paulo': 'São Paulo / Brasília',
  'America/Manaus': 'Manaus',
  'America/Rio_Branco': 'Rio Branco',
  'America/Noronha': 'Fernando de Noronha',
};

class RegionPicker extends StatelessWidget {
  const RegionPicker({
    required this.controller,
    required this.enabled,
    super.key,
  });
  final TextEditingController controller;
  final bool enabled;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: !enabled
        ? null
        : () async {
            final selected = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                builder: (_) => _RegionPage(current: controller.text),
              ),
            );
            if (selected != null) controller.text = selected;
          },
    child: ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => Text(
        'Região dos horários: ${treatmentRegions[value.text] ?? value.text}',
      ),
    ),
  );
}

class _RegionPage extends StatefulWidget {
  const _RegionPage({required this.current});
  final String current;
  @override
  State<_RegionPage> createState() => _RegionPageState();
}

class _RegionPageState extends State<_RegionPage> {
  late final custom = TextEditingController(text: widget.current);
  @override
  void dispose() {
    custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: 'Região dos horários',
    children: [
      const Text(
        'Escolha a região onde o tratamento será seguido. Os horários usam essa região, mesmo em viagens.',
      ),
      for (final region in treatmentRegions.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context, region.key),
            child: Text(region.value),
          ),
        ),
      const Divider(height: 32),
      const Text('Outra região'),
      TextField(
        controller: custom,
        decoration: const InputDecoration(
          labelText: 'Identificador da região',
          helperText: 'Formato IANA. Exemplo: Europe/Lisbon',
          helperMaxLines: 4,
        ),
      ),
      FilledButton(
        onPressed: () {
          if (custom.text.trim().isNotEmpty) {
            Navigator.pop(context, custom.text.trim());
          }
        },
        child: const Text('Usar esta região'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
    ],
  );
}
