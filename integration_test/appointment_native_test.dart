import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cuidarbem/application/appointment_plan.dart';
import 'package:cuidarbem/models/consulta_model.dart';
import 'package:cuidarbem/services/appointment_alarm_coordinator.dart';
import 'package:cuidarbem/services/clinical_store.dart';
import 'package:cuidarbem/services/notification_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'agenda Android: agenda avisos privados, observa disparo e cancela versao antiga',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SafeArea(
              child: Text('Teste local da agenda CuidarBem, sem dados reais.'),
            ),
          ),
        ),
      );
      final native = NotificationService();
      await native.initialize();
      final caps = await native.capabilities();
      expect(
        caps.enabled,
        isTrue,
        reason: 'Permita notificações manualmente e repita; nenhuma permissão será concedida pelo teste.',
      );
      var local = await EncryptedClinicalStore.open('stage7-native-fixture');
      final alarms = AppointmentAlarmCoordinator(native);
      // Fixture exclusiva do transporte nativo: segundos encurtam a observacao.
      // Nao representa espera de 24h/2h nem payload aceito pelo backend.
      final at = DateTime.now().toUtc().add(
        const Duration(hours: 2, seconds: 30),
      );
      final a = ConsultaModel({
        'id_consulta': 'stage7-native',
        'versao': 1,
        'descricao': 'Fixture local',
        'tipo': 'exame',
        'local': 'Local fictício',
        'especialidade': '',
        'data_hora': at.toIso8601String(),
        'horario_local': civilTime(appointmentWall(at, 'America/Sao_Paulo')),
        'fuso': 'America/Sao_Paulo',
        'cancelada': false,
        'requer_jejum': true,
        'instrucoes_jejum': 'Orientação fictícia',
        'inicio_jejum': at.subtract(const Duration(hours: 1)).toIso8601String(),
        'avisos_jejum': [
          at
              .subtract(const Duration(hours: 1, minutes: 59, seconds: 50))
              .toIso8601String(),
        ],
      });
      try {
        await alarms.reconcile(local, []);
        await alarms.reconcile(local, [a]);
        final registry = (await local.read('appointment_alarms'))!;
        expect(registry, hasLength(3));
        final ids = registry.values.map((e) => (e as Map)['id'] as int).toSet();
        expect(ids.every((i) => i < -100000), isTrue);
        final pending = await native.plugin.pendingNotificationRequests();
        expect(pending.where((n) => ids.contains(n.id)).length, 3);
        for (final n in pending.where((n) => ids.contains(n.id))) {
          expect(n.title, 'CuidarBem: lembrete');
          expect(n.body, contains('Abra o aplicativo'));
        }
        final token = (registry.values.first as Map)['token'] as String;
        await local.close();
        local = await EncryptedClinicalStore.open('stage7-native-fixture');
        expect(await alarms.resolve(local, token), a.id);
        var delivered = false;
        for (var n = 0; n < 100; n++) {
          await tester.pump(const Duration(seconds: 1));
          if ((await native.plugin.getActiveNotifications()).any(
            (n) => ids.contains(n.id),
          )) {
            delivered = true;
            break;
          }
        }
        expect(
          delivered,
          isTrue,
          reason: 'Aviso não observado em 100 segundos; verificar precisão/restrições do aparelho.',
        );
        await alarms.reconcile(local, [
          ConsultaModel({...a.data, 'versao': 2}),
        ]);
        expect(
          (await native.plugin.pendingNotificationRequests()).any(
            (n) => ids.contains(n.id),
          ),
          isFalse,
        );
        expect(
          (await native.plugin.getActiveNotifications()).any(
            (n) => ids.contains(n.id),
          ),
          isFalse,
        );
        await alarms.reconcile(local, [
          ConsultaModel({...a.data, 'versao': 2, 'cancelada': true}),
        ]);
        expect(await local.read('appointment_alarms'), isEmpty);
      } finally {
        await alarms.reconcile(local, []);
        await local.remove('appointment_alarms');
        await local.close();
      }
    },
  );
}
