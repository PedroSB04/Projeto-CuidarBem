import 'dart:async';

import 'package:cuidarbem_platform_probe/probe_cubit.dart';
import 'package:cuidarbem_platform_probe/probe_services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_probe_services.dart';

void main() {
  final now = DateTime.utc(2026, 11, 24, 13);
  late FakeProbeServices services;
  late ProbeCubit cubit;
  setUp(() {
    services = FakeProbeServices();
    cubit = ProbeCubit(services, clock: () => now);
  });
  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
  });

  test('inicialização falha explicitamente e pode ser repetida', () async {
    services.initializeFailure = const ProbeFailure('Fuso indisponível.');
    await cubit.initialize();
    expect(cubit.state.ready, isFalse);
    expect(cubit.state.message, 'Fuso indisponível.');
    services.initializeFailure = null;
    await cubit.initialize();
    expect(cubit.state.ready, isTrue);
  });

  test(
    'agendamento comum e adiamento usam instantes UTC e prazos distintos',
    () async {
      await cubit.initialize();
      await cubit.schedule();
      expect(services.scheduledAt, now.add(const Duration(minutes: 1)));
      await cubit.schedule(snooze: true);
      expect(services.scheduledAt, now.add(const Duration(minutes: 15)));
    },
  );

  test('duplo toque durante agendamento não duplica a solicitação', () async {
    await cubit.initialize();
    services.scheduleGate = Completer<void>();
    final first = cubit.schedule();
    final second = cubit.schedule();
    expect(services.scheduleCalls, 1);
    services.scheduleGate!.complete();
    await Future.wait([first, second]);
    expect(services.scheduleCalls, 1);
    expect(cubit.state.busy, isFalse);
  });

  test(
    'permissão recusada não é apresentada como agendamento concluído',
    () async {
      await cubit.initialize();
      services.scheduleFailure = const ProbeFailure('Autorize notificações.');
      await cubit.schedule();
      expect(cubit.state.scheduledAt, isNull);
      expect(cubit.state.message, 'Autorize notificações.');
    },
  );

  test('cancelamento limpa o agendamento e estado de alarme aberto', () async {
    await cubit.initialize();
    await cubit.schedule();
    services.onAction!('open');
    expect(cubit.state.alarmOpened, isTrue);
    await cubit.cancel();
    expect(cubit.state.scheduledAt, isNull);
    expect(cubit.state.alarmOpened, isFalse);
  });

  test(
    'navegação é limitada às páginas visíveis; inicialização não liga',
    () async {
      await cubit.initialize();
      cubit.navigate(-1);
      expect(cubit.state.page, 0);
      cubit.navigate(1);
      cubit.navigate(1);
      cubit.navigate(1);
      expect(cubit.state.page, 2);
      expect(services.callRequests, 0);
    },
  );

  test(
    'interrupção do ciclo de vida para áudio mesmo durante operação ocupada',
    () async {
      await cubit.initialize();
      services.scheduleGate = Completer<void>();
      final scheduling = cubit.schedule();
      await cubit.suspendAudio();
      expect(services.stopRequests, 1);
      expect(cubit.state.busy, isTrue);
      services.scheduleGate!.complete();
      await scheduling;
    },
  );

  test('fechamento libera recursos e tolera callback tardio', () async {
    await cubit.initialize();
    await cubit.close();
    services.onAction!('open');
    expect(services.disposed, isTrue);
    expect(cubit.isClosed, isTrue);
  });
}
