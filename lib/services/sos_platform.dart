import 'package:flutter/services.dart';

import 'tts_service.dart';

class SosCapabilities {
  const SosCapabilities({
    this.canDial = false,
    this.directPermission = false,
    this.screenReader = false,
  });
  final bool canDial, directPermission, screenReader;
}

abstract class SosPlatform {
  Future<SosCapabilities> capabilities();
  Future<bool> requestDirectPermission();
  Future<bool> signal();
  Future<void> stopSignal();
  Future<String> call(String number, {required bool direct});
}

class NativeSosPlatform implements SosPlatform {
  static const channel = MethodChannel('local.cuidarbem/sos');
  @override
  Future<SosCapabilities> capabilities() async {
    try {
      final value = await channel.invokeMapMethod<String, dynamic>(
        'capabilities',
      );
      return SosCapabilities(
        canDial: value?['canDial'] == true,
        directPermission: value?['directPermission'] == true,
        screenReader: value?['screenReader'] == true,
      );
    } on MissingPluginException {
      return const SosCapabilities();
    }
  }

  @override
  Future<bool> requestDirectPermission() async =>
      await channel.invokeMethod<bool>('requestDirectPermission') == true;
  @override
  Future<bool> signal() async {
    await TtsService.stopAll();
    return await channel.invokeMethod<bool>('signal') == true;
  }

  @override
  Future<void> stopSignal() async {
    await channel.invokeMethod<void>('stopSignal');
  }

  @override
  Future<String> call(String number, {required bool direct}) async {
    if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(number)) {
      throw PlatformException(code: 'invalid_number');
    }
    return await channel.invokeMethod<String>('call', {
          'number': number,
          'direct': direct,
        }) ??
        'unknown';
  }
}
