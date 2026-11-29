import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'dart:async';

class ScannerVinculoScreen extends StatefulWidget {
  const ScannerVinculoScreen({super.key});
  @override
  State<ScannerVinculoScreen> createState() => _ScannerVinculoScreenState();
}

class _ScannerVinculoScreenState extends State<ScannerVinculoScreen>
    with WidgetsBindingObserver {
  final controller = MobileScannerController();
  bool found = false;
  String? cameraMessage;
  Future<void> setScanning(bool active) async {
    try {
      if (active) {
        await controller.start();
      } else {
        await controller.stop();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => cameraMessage = 'Câmera indisponível. Volte e digite o código.',
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!controller.value.hasCameraPermission) return;
    unawaited(setScanning(state == AppLifecycleState.resumed && !found));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ler convite')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Aponte a câmera para o QR Code do convite.'),
          if (cameraMessage != null) Text(cameraMessage!),
          SizedBox(
            height: 250,
            child: MobileScanner(
              controller: controller,
              errorBuilder: (_, _) => const Center(
                child: Text(
                  'Câmera indisponível ou sem permissão. Volte e digite o código.',
                ),
              ),
              onDetect: (capture) {
                if (found) return;
                for (final barcode in capture.barcodes) {
                  final value = barcode.rawValue?.trim();
                  if (value != null &&
                      RegExp(r'^[A-Za-z0-9]{6}$').hasMatch(value)) {
                    found = true;
                    unawaited(setScanning(false));
                    Navigator.pop(context, value.toUpperCase());
                    break;
                  }
                }
              },
            ),
          ),
          const Text('Se não conseguir ler, use a digitação do código.'),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar para digitar o código'),
          ),
        ],
      ),
    ),
  );
}
