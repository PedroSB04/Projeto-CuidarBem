import 'package:material_ui/material_ui.dart';

import '../models/clinical_models.dart';
import 'ui_components.dart';

class StockChange {
  const StockChange(this.delta, this.reason);
  final int delta;
  final String reason;
}

class StockMovementScreen extends StatefulWidget {
  const StockMovementScreen({required this.medication, super.key});
  final Map<String, dynamic> medication;
  @override
  State<StockMovementScreen> createState() => _StockMovementScreenState();
}

class _StockMovementScreenState extends State<StockMovementScreen> {
  final amount = TextEditingController(), note = TextEditingController();
  bool adding = true, reviewing = false, submitted = false;
  String? error;
  int delta = 0;
  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  void review() {
    try {
      final value = parseQuantity(amount.text);
      if (value == 0) {
        throw const FormatException('Informe uma quantidade maior que zero.');
      }
      if (!adding && value > (widget.medication['estoque_milesimos'] as int)) {
        throw const FormatException(
          'A retirada não pode ser maior que o estoque exibido. Atualize o estoque se necessário.',
        );
      }
      if (note.text.trim().isEmpty || note.text.trim().length > 200) {
        throw const FormatException(
          'Informe o motivo em até 200 caracteres. Exemplo: compra, perda ou correção.',
        );
      }
      setState(() {
        delta = adding ? value : -value;
        reviewing = true;
        error = null;
      });
    } on FormatException catch (e) {
      setState(() => error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final med = widget.medication;
    final balance = med['estoque_milesimos'] as int;
    final unit = med['unidade_estoque'];
    return TaskPage(
      title: 'Atualizar estoque',
      children: [
        Text(
          '${med['nome_remedio']}',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        StatusNotice('Estoque informado: ${quantity(balance)} $unit'),
        if (!reviewing) ...[
          const Text('O que aconteceu com o estoque?'),
          FilledButton.tonal(
            onPressed: () => setState(() => adding = true),
            child: Text('${adding ? '✓ ' : ''}Adicionar unidades'),
          ),
          FilledButton.tonal(
            onPressed: () => setState(() => adding = false),
            child: Text('${!adding ? '✓ ' : ''}Retirar unidades'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Quantidade em $unit',
              helperText: 'Digite apenas a quantidade, sem sinal de menos.',
              helperMaxLines: 4,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: note,
            maxLength: 200,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Motivo',
              hintText: 'Ex.: compra, perda ou correção de contagem',
            ),
          ),
          if (error != null) StatusNotice(error!, warning: true),
          FilledButton(
            onPressed: review,
            child: const Text('Revisar alteração'),
          ),
        ] else ...[
          ContentCard(
            children: [
              Text(
                adding
                    ? 'Adicionar ${quantity(delta)} $unit'
                    : 'Retirar ${quantity(-delta)} $unit',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text('Saldo previsto: ${quantity(balance + delta)} $unit'),
              Text('Motivo: ${note.text.trim()}'),
            ],
          ),
          const Text(
            'A alteração será enviada para confirmação. Se outro cuidador atualizar o estoque, o saldo final poderá ser diferente.',
          ),
          FilledButton(
            onPressed: submitted
                ? null
                : () {
                    if (submitted) return;
                    setState(() => submitted = true);
                    Navigator.pop(
                      context,
                      StockChange(delta, note.text.trim()),
                    );
                  },
            child: const Text('Confirmar alteração'),
          ),
          TextButton(
            onPressed: () => setState(() => reviewing = false),
            child: const Text('Corrigir informações'),
          ),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar sem alterar'),
        ),
      ],
    );
  }
}
