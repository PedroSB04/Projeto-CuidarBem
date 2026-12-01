import 'package:flutter_tts/flutter_tts.dart';

import 'dart:io';

import 'package:flutter/services.dart';

class TtsService {
  static final _engine = FlutterTts();
  static int _globalGeneration = 0;
  static Future<void> stopAll() async {
    _globalGeneration++;
    await _engine.stop();
    if (Platform.isAndroid) await _guard.invokeMethod<void>('end');
  }

  TtsService({bool? android}) : _android = android ?? Platform.isAndroid {
    if (_android) {
      _guard.setMethodCallHandler((call) async {
        if (call.method == 'interrupted') await stopAll();
      });
    }
    _tts.setCompletionHandler(() {
      if (_android) _guard.invokeMethod<void>('end');
    });
  }
  static const _guard = MethodChannel('local.cuidarbem/audio_guard');
  final bool _android;
  final _tts = _engine;
  int _generation = 0;
  Future<void> stop() async {
    _generation++;
    await _tts.stop();
    if (_android) await _guard.invokeMethod<void>('end');
  }

  Future<void> speak(String text) async {
    await stop();
    final generation = _generation;
    final globalGeneration = _globalGeneration;
    final voices = await _tts.getVoices;
    if (voices is! List) throw StateError('Voz indisponível.');
    final candidates = voices.whereType<Map>().where(
      (v) =>
          '${v['locale']}'.replaceAll('_', '-').toLowerCase() == 'pt-br' &&
          (!_android ||
              [
                '0',
                'false',
              ].contains('${v['network_required']}'.toLowerCase())),
    );
    Map? voice = candidates.firstOrNull;
    if (voice == null && _android) {
      final checked = await _guard.invokeMapMethod<String, dynamic>(
        'checkPortugueseVoice',
      );
      if (checked?['ready'] == true) voice = checked;
    }
    if (voice == null) {
      throw StateError(
        'Instale uma voz pt-BR offline nas configurações de fala.',
      );
    }
    final selected = await _tts.setVoice({
      'name': '${voice['name']}',
      'locale': '${voice['locale']}',
    });
    if (selected != 1) {
      throw StateError(
        'O mecanismo de voz mudou. Reabra o aplicativo para preparar a voz.',
      );
    }
    await _tts.setSpeechRate(0.4);
    await _tts.awaitSpeakCompletion(true);
    if (generation == _generation && globalGeneration == _globalGeneration) {
      if (_android && await _guard.invokeMethod<bool>('begin') != true) {
        throw StateError('Áudio ocupado por outro serviço.');
      }
      if (generation != _generation || globalGeneration != _globalGeneration) {
        return;
      }
      final spoken = await _tts.speak(text);
      if (generation == _generation && spoken != 1) {
        throw StateError('A fala não foi concluída pelo mecanismo de voz.');
      }
    }
  }
}
