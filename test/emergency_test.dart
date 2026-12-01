import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cuidarbem/application/emergency_cubit.dart';
import 'package:cuidarbem/application/dose_sync.dart';
import 'package:cuidarbem/models/emergency_contact.dart';
import 'package:cuidarbem/services/emergency_repository.dart';
import 'package:cuidarbem/services/sos_platform.dart';

import 'dose_sync_test.dart' show MemoryStore;

EmergencyContact fixtureContact([int version = 1]) => EmergencyContact(
  version: version,
  name: 'Contato fictício',
  number: '+12025550123',
  caregiver: 'care',
  updatedAt: DateTime.utc(2026, 12, 1),
);

class EmergencyRepoFake implements EmergencyRepository {
  @override
  String? currentActor = 'elder';
  EmergencyContact? contact = fixtureContact();
  String? failure;
  final writes = <Map<String, dynamic>>[];
  @override
  Stream<void> changes(String elder) => const Stream.empty();
  @override
  Future<EmergencyContact?> fetch(String elder) async {
    if (failure != null) throw ClinicalFailure(failure!);
    return contact;
  }

  @override
  Future<void> save(Map<String, dynamic> request) async {
    writes.add(request);
    if (failure != null) throw ClinicalFailure(failure!);
    contact = EmergencyContact(
      version: (contact?.version ?? 0) + 1,
      name: 'Contato fictício',
      number: request['phone'] as String,
      caregiver: currentActor,
    );
  }

  @override
  Future<void> clear(Map<String, dynamic> request) async {
    writes.add(request);
    contact = EmergencyContact(version: (contact?.version ?? 0) + 1);
  }
}

class SosPlatformFake implements SosPlatform {
  SosCapabilities caps = const SosCapabilities(canDial: true);
  Completer<void>? signalGate, callGate;
  String? callError;
  bool signalError = false;
  int signals = 0, stops = 0, permissions = 0;
  final calls = <Map<String, dynamic>>[];
  @override
  Future<SosCapabilities> capabilities() async => caps;
  @override
  Future<bool> requestDirectPermission() async {
    permissions++;
    return caps.directPermission;
  }

  @override
  Future<bool> signal() async {
    signals++;
    await signalGate?.future;
    if (signalError) throw StateError('audio unavailable');
    return true;
  }

  @override
  Future<void> stopSignal() async {
    stops++;
  }

  @override
  Future<String> call(String number, {required bool direct}) async {
    calls.add({'number': number, 'direct': direct});
    await callGate?.future;
    if (callError != null) throw PlatformException(code: callError!);
    return direct ? 'direct_requested' : 'dialer_opened';
  }
}

void main() {
  test(
    'telefone rejeita URI/USSD/ramais e não altera o DDI implicitamente',
    () {
      expect(normalizeEmergencyPhone('+1 (202) 555-0123'), '+12025550123');
      for (final value in [
        '*12345678#',
        'tel:12025550123',
        '12345678;2',
        '12345678,2',
        '１２３４５６７８',
        '123',
        '++12025550123',
      ]) {
        expect(() => normalizeEmergencyPhone(value), throwsFormatException);
      }
      expect(
        () => EmergencyContact.fromMap({
          'ativo': true,
          'versao': 1,
          'nome': 'X',
          'telefone': '*12345678#',
          'cuidador_uid': 'care',
        }),
        throwsFormatException,
      );
    },
  );
  test('SOS offline usa contato criptografado recebido sem gravar servidor nem pedir permissão', () async {
    final local = MemoryStore(),
        repo = EmergencyRepoFake()..failure = 'unavailable',
        phone = SosPlatformFake();
    await local.write('emergency:elder', fixtureContact().toMap());
    final c = EmergencyCubit(
      actor: 'elder',
      elder: 'elder',
      openStore: () async => local,
      repository: repo,
      platform: phone,
    );
    addTearDown(c.close);
    await c.start();
    expect(c.state.online, isFalse);
    await c.trigger();
    expect(phone.calls.single['direct'], false);
    expect(phone.permissions, 0);
    expect(repo.writes, isEmpty);
    expect(c.state.message, contains('Discador aberto'));
  });
  test(
    'um toque autorizado solicita chamada; duplo toque e cooldown não duplicam',
    () async {
      var now = DateTime.utc(2026, 12, 1);
      final repo = EmergencyRepoFake(),
          phone = SosPlatformFake()
            ..caps = const SosCapabilities(
              canDial: true,
              directPermission: true,
            )
            ..callGate = Completer<void>();
      final c = EmergencyCubit(
        actor: 'elder',
        elder: 'elder',
        openStore: () async => MemoryStore(),
        repository: repo,
        platform: phone,
        clock: () => now,
      );
      addTearDown(c.close);
      await c.start();
      final pending = c.trigger();
      await Future<void>.delayed(Duration.zero);
      await c.trigger();
      expect(phone.calls, hasLength(1));
      expect(phone.calls.single['direct'], true);
      phone.callGate!.complete();
      await pending;
      phone.callGate = null;
      expect(c.state.message, contains('não confirma atendimento'));
      await c.trigger();
      expect(phone.calls, hasLength(1));
      now = now.add(const Duration(seconds: 11));
      await c.trigger();
      expect(phone.calls, hasLength(2));
    },
  );
  test('falha no sinal não bloqueia ligação; permissão revogada não causa retry automático', () async {
    final phone = SosPlatformFake()
      ..caps = const SosCapabilities(canDial: true, directPermission: true)
      ..signalError = true
      ..callError = 'permission_denied';
    final c = EmergencyCubit(
      actor: 'elder',
      elder: 'elder',
      openStore: () async => MemoryStore(),
      repository: EmergencyRepoFake(),
      platform: phone,
    );
    addTearDown(c.close);
    await c.start();
    await c.trigger();
    expect(phone.calls, hasLength(1));
    expect(c.state.message, contains('sem permissão'));
    phone.callError = null;
    await c.trigger(dialOnly: true);
    expect(phone.calls, hasLength(2));
    expect(phone.calls.last['direct'], false);
  });
  test('troca de conta, saída do primeiro plano ou troca de contato durante sinal impedem telefonia', () async {
    for (final mode in ['account', 'background', 'contact']) {
      final repo = EmergencyRepoFake(),
          phone = SosPlatformFake()..signalGate = Completer<void>();
      final local = MemoryStore();
      final c = EmergencyCubit(
        actor: 'elder',
        elder: 'elder',
        openStore: () async => local,
        repository: repo,
        platform: phone,
      );
      await c.start();
      final pending = c.trigger();
      await Future<void>.delayed(Duration.zero);
      if (mode == 'account') repo.currentActor = 'other';
      if (mode == 'background') c.foreground = false;
      if (mode == 'contact') {
        repo.contact = fixtureContact(2);
        await c.refresh();
      }
      phone.signalGate!.complete();
      await pending;
      expect(phone.calls, isEmpty, reason: mode);
      await c.close();
    }
  });
  test('recusa de acesso limpa cache e bloqueia SOS; sem telefonia não inicia chamada', () async {
    final local = MemoryStore(),
        repo = EmergencyRepoFake(),
        phone = SosPlatformFake()..caps = const SosCapabilities();
    final c = EmergencyCubit(
      actor: 'elder',
      elder: 'elder',
      openStore: () async => local,
      repository: repo,
      platform: phone,
    );
    addTearDown(c.close);
    await c.start();
    await c.trigger();
    expect(phone.calls, isEmpty);
    repo.failure = 'permission-denied';
    await c.refresh();
    expect(c.state.contact, isNull);
    expect(await local.read('emergency:elder'), isNull);
    await c.trigger();
    expect(phone.calls, isEmpty);
  });
  test('leitor de tela não recebe sinal automático e configurar permissão não faz ligação', () async {
    final phone = SosPlatformFake()
      ..caps = const SosCapabilities(canDial: true, screenReader: true);
    final c = EmergencyCubit(
      actor: 'elder',
      elder: 'elder',
      openStore: () async => MemoryStore(),
      repository: EmergencyRepoFake(),
      platform: phone,
    );
    addTearDown(c.close);
    await c.start();
    await c.requestPermission();
    expect(phone.calls, isEmpty);
    await c.trigger();
    expect(phone.signals, 0);
    expect(phone.calls, hasLength(1));
  });
  test('NativeSosPlatform recusa número malicioso antes de enviar qualquer intent ao canal', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    var invoked = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(NativeSosPlatform.channel, (_) async {
      invoked++;
      return 'direct_requested';
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(NativeSosPlatform.channel, null),
    );
    await expectLater(
      NativeSosPlatform().call('*123#', direct: true),
      throwsA(isA<PlatformException>()),
    );
    expect(invoked, 0);
  });
}
