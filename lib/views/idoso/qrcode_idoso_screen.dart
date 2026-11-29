import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Conteúdo de convite reutilizado pela tela do idoso. A validade vem do servidor.
class QrCodeIdosoScreen extends StatelessWidget {
  const QrCodeIdosoScreen({required this.code, super.key});
  final String code;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: 'Código de convite ${code.split('').join(' ')}',
        child: Text('Convite: $code', style: const TextStyle(fontSize: 28)),
      ),
      const Text(
        'Uso único, válido por até dez minutos. Um novo convite substitui o anterior.',
      ),
      Center(
        child: Semantics(
          label: 'QR Code do convite. O mesmo código pode ser digitado pelo cuidador.',
          child: QrImageView(
            data: code,
            size: 200,
            backgroundColor: Colors.white,
          ),
        ),
      ),
    ],
  );
}
