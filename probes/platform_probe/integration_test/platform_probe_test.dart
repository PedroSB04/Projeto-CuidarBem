import 'dart:async';

import 'package:cuidarbem_platform_probe/probe_services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'integração real: fuso, agendamento, entrega em background, áudio e bloqueio de número inválido',
    (tester) async {
      final services = NativeProbeServices();
      final report = <String, dynamic>{};
      try {
        final caps = await services.initialize((_) {});
        expect(caps.timeZone, isNotEmpty);
        expect(caps.platform, 'Android');
        expect(
          caps.notifications,
          isTrue,
          reason: 'Conceda POST_NOTIFICATIONS no emulador antes deste teste.',
        );
        expect(
          caps.exactAlarms,
          isTrue,
          reason:
              'Conceda acesso a alarmes exatos no emulador antes deste teste.',
        );
        report['timeZone'] = caps.timeZone;
        await services.cancel();
        await services.schedule(
          DateTime.now().toUtc().add(const Duration(minutes: 1)),
        );
        expect(await services.pendingCount(), 1);
        await services.cancel();
        expect(await services.pendingCount(), 0);
        report['scheduleAndCancel'] = 'passed';
        await expectLater(
          services.requestCall('190', direct: true),
          throwsA(isA<ProbeFailure>()),
        );
        report['invalidPhoneBlocked'] = true;
        await services.playAlert();
        await services.stopAudio();
        report['audioRequest'] = 'accepted; audibility not verified';
        try {
          await services.speak().timeout(const Duration(seconds: 10));
          report['offlineVoice'] = 'request accepted; audibility not verified';
        } on ProbeFailure catch (_) {
          report['offlineVoice'] = 'pt-BR offline voice unavailable';
        } on TimeoutException catch (_) {
          report['offlineVoice'] = 'query timed out; not verified';
        }
        await services.stopAudio();
        final scheduledAt = DateTime.now().toUtc().add(
          const Duration(seconds: 8),
        );
        await services.schedule(scheduledAt);
        final moved = await const MethodChannel(
          'local.cuidarbem/platform_probe',
        ).invokeMethod<bool>('moveToBackground');
        expect(
          moved,
          isTrue,
          reason: 'O sistema precisa confirmar a ida para background.',
        );
        report['moveToBackgroundAccepted'] = true;
        await tester.runAsync(() async {
          final deadline = DateTime.now().add(const Duration(seconds: 30));
          while (DateTime.now().isBefore(deadline)) {
            if (await services.activeCount() > 0) return;
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
          fail('Notificação não foi observada no prazo de 30 segundos.');
        });
        expect(await services.activeCount(), greaterThan(0));
        report['notificationObservedAfterScheduledMilliseconds'] =
            DateTime.now().toUtc().difference(scheduledAt).inMilliseconds;
        report['notificationDeliveredInBackground'] = true;
        await services.cancel();
      } finally {
        binding.reportData = report;
        await services.dispose();
      }
    },
  );
}
