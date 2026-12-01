import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cuidarbem/services/sos_platform.dart';
import 'package:cuidarbem/services/clinical_store.dart';
import 'package:cuidarbem/models/emergency_contact.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final evidence = <String, dynamic>{'calls_requested': 0};
  testWidgets('SOS: ponte real e validacao nativa sem criar intent de ligacao', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Text(
              'Verificação local do SOS. Nenhuma ligação será feita.',
            ),
          ),
        ),
      ),
    );
    final phone = NativeSosPlatform();
    final caps = await phone.capabilities();
    evidence.addAll({
      'dialer_available': caps.canDial,
      'direct_permission': caps.directPermission,
      'screen_reader': caps.screenReader,
    });
    expect(
      caps.canDial,
      isTrue,
      reason: 'Discador indisponível neste dispositivo.',
    );
    for (final number in [
      '*12345678#',
      'tel:+12025550123',
      '12345678;1',
      '123',
    ]) {
      expect(
        await NativeSosPlatform.channel.invokeMethod<bool>('validateNumber', {
          'number': number,
        }),
        isFalse,
      );
      // Numero sempre invalido: a ponte deve recusar ANTES de criar um intent.
      await expectLater(
        NativeSosPlatform.channel.invokeMethod<String>('call', {
          'number': number,
          'direct': true,
        }),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            'invalid_number',
          ),
        ),
      );
    }
    expect(
      await NativeSosPlatform.channel.invokeMethod<bool>('validateNumber', {
        'number': '+12025550123',
      }),
      isTrue,
    );
    binding.reportData = evidence;
  });
  testWidgets(
    'SOS: sinal breve sem telefonia, respeitando leitor de tela e audio ocupado',
    (t) async {
      final phone = NativeSosPlatform();
      final caps = await phone.capabilities();
      try {
        final accepted = await phone.signal();
        evidence['signal_accepted'] = accepted;
        if (caps.screenReader) {
          expect(accepted, isFalse);
        } else if (!accepted) {
          markTestSkipped(
            'Áudio ocupado ou foco não concedido; não equivale a sinal audível aprovado.',
          );
        } else {
          expect(accepted, isTrue);
        }
        binding.reportData = evidence;
      } finally {
        await phone.stopSignal();
      }
    },
  );
  testWidgets(
    'SOS: contato fica em base criptografada exclusiva e reabre sem rede',
    (t) async {
      var local = await EncryptedClinicalStore.open('stage8-sos-fixture');
      final contact = EmergencyContact(
        version: 1,
        name: 'Contato fictício',
        number: '+12025550123',
        caregiver: 'fixture',
      );
      try {
        await local.write('emergency:stage8-sos-fixture', contact.toMap());
        await local.close();
        local = await EncryptedClinicalStore.open('stage8-sos-fixture');
        final restored = EmergencyContact.fromMap(
          (await local.read('emergency:stage8-sos-fixture'))!,
        );
        expect(restored.number, contact.number);
        expect(restored.active, isTrue);
      } finally {
        await local.remove('emergency:stage8-sos-fixture');
        await local.close();
      }
      binding.reportData = evidence;
    },
  );
}
