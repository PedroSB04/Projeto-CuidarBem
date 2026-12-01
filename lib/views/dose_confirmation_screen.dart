import 'package:material_ui/material_ui.dart';

import 'ui_components.dart';

/// Recolhe a intenção; somente o chamador persiste pelo caso de uso autorizado.
class DoseConfirmationScreen extends StatefulWidget {
  const DoseConfirmationScreen({
    required this.dose,
    required this.taken,
    required this.caregiver,
    super.key,
  });
  final Map<String, dynamic> dose;
  final bool taken, caregiver;
  @override
  State<DoseConfirmationScreen> createState() => _DoseConfirmationScreenState();
}

class _DoseConfirmationScreenState extends State<DoseConfirmationScreen> {
  final reason = TextEditingController();
  String? error;
  bool submitted = false;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TaskPage(
    title: widget.taken ? 'Confirmar tomada' : 'Dose não tomada',
    children: [
      ContentCard(
        children: [
          Text(
            '${widget.dose['nome_remedio']}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Text('${widget.dose['dosagem']}'),
          Text(friendlyDateTime(widget.dose['horario_local'] as String?)),
          Text('Região: ${widget.dose['fuso']}'),
        ],
      ),
      Text(
        widget.taken
            ? 'Esta dose já foi tomada? Confirme somente depois da tomada.'
            : 'Este registro informa que a dose não foi tomada. O estoque não será reduzido.',
      ),
      if (widget.caregiver || !widget.taken) ...[
        const SizedBox(height: 16),
        TextField(
          controller: reason,
          maxLength: 200,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: widget.taken
                ? 'Como você confirmou a tomada?'
                : 'Por que não foi tomada?',
            hintText: widget.taken
                ? 'Ex.: acompanhei a tomada'
                : 'Informe o motivo',
          ),
        ),
      ],
      if (error != null) StatusNotice(error!, warning: true),
      FilledButton(
        onPressed: submitted
            ? null
            : () {
                if (submitted) return;
                if ((widget.caregiver || !widget.taken) &&
                    reason.text.trim().isEmpty) {
                  setState(() => error = 'Informe o motivo para continuar.');
                  return;
                }
                setState(() => submitted = true);
                Navigator.pop(context, reason.text.trim());
              },
        child: Text(
          widget.taken ? 'Confirmar: dose tomada' : 'Confirmar: não foi tomada',
        ),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar sem registrar'),
      ),
    ],
  );
}
