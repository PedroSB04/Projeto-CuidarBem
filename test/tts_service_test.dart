import 'package:flutter/services.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:cuidarbem/services/tts_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const tts = MethodChannel('flutter_tts'),
      guard = MethodChannel('local.cuidarbem/audio_guard');
  final binding =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  bool regional = false, focus = true;
  final spoken = <String>[];
  Completer<void>? voicesGate;
  setUp(() {
    regional = false;
    focus = true;
    spoken.clear();
    voicesGate = null;
    binding.setMockMethodCallHandler(tts, (call) async {
      if (call.method == 'getVoices') {
        await voicesGate?.future;
        return [
          {
            'name': 'por-default',
            'locale': 'por-default',
            'network_required': '0',
          },
        ];
      }
      if (call.method == 'speak') {
        spoken.add(
          call.arguments is Map
              ? (call.arguments as Map)['text'] as String
              : call.arguments as String,
        );
      }
      return 1;
    });
    binding.setMockMethodCallHandler(guard, (call) async {
      if (call.method == 'checkPortugueseVoice') {
        return {
          'ready': regional,
          'name': 'por-default',
          'locale': 'por-default',
        };
      }
      if (call.method == 'begin') return focus;
      return null;
    });
  });
  test(
    'SOS interrompe preparação pendente de voz sem deixar fala iniciar depois',
    () async {
      voicesGate = Completer<void>();
      regional = true;
      final service = TtsService(android: true);
      final pending = service.speak('Não deve falar depois do SOS');
      await Future<void>.delayed(Duration.zero);
      await TtsService.stopAll();
      voicesGate!.complete();
      await pending;
      expect(spoken, isEmpty);
      await service.stop();
    },
  );
  tearDown(() {
    binding.setMockMethodCallHandler(tts, null);
    binding.setMockMethodCallHandler(guard, null);
  });
  test(
    'voz Samsung generica so e aceita com prova regional offline positiva',
    () async {
      final service = TtsService(android: true);
      await expectLater(service.speak('Teste'), throwsStateError);
      expect(spoken, isEmpty);
      regional = true;
      await service.speak('Teste');
      expect(spoken, ['Teste']);
      await service.stop();
    },
  );
  test('audio ocupado impede fala mesmo com voz offline disponivel', () async {
    regional = true;
    focus = false;
    final service = TtsService(android: true);
    await expectLater(service.speak('Teste'), throwsStateError);
    expect(spoken, isEmpty);
    await service.stop();
  });
}
