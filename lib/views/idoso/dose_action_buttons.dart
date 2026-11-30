import 'package:material_ui/material_ui.dart';

class DoseActionButtons extends StatelessWidget {
  const DoseActionButtons({
    required this.description,
    required this.onTaken,
    required this.onSnooze,
    super.key,
  });
  final String description;
  final VoidCallback? onTaken, onSnooze;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: 'Confirmar tomada de $description',
        child: FilledButton(
          onPressed: onTaken,
          child: const ExcludeSemantics(child: Text('JÁ TOMEI')),
        ),
      ),
      const SizedBox(height: 12),
      Semantics(
        label: 'Adiar lembrete de $description por quinze minutos',
        child: OutlinedButton(
          onPressed: onSnooze,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(56, 56),
            textStyle: const TextStyle(fontSize: 20),
            foregroundColor: const Color(0xff573700),
            backgroundColor: const Color(0xffffe7a0),
            side: const BorderSide(color: Color(0xff735000)),
          ),
          child: const ExcludeSemantics(child: Text('LEMBRAR EM 15 MINUTOS')),
        ),
      ),
    ],
  );
}
