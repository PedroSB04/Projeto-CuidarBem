import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cuidarbem/models/clinical_models.dart';
import 'package:cuidarbem/services/clinical_store.dart';
import 'package:cuidarbem/services/notification_service.dart';
import 'package:cuidarbem/services/alarm_coordinator.dart';
import 'package:cuidarbem/services/tts_service.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/services.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'migracao SQLCipher v1 preserva fila anterior e permite adiamento',
    (tester) async {
      final old = await EncryptedClinicalStore.open('stage5-migration-fixture');
      await old.database.delete('operations');
      await old.enqueue(
        const DoseOperation(
          actor: 'stage5-migration-fixture',
          id: 'migration',
          data: {
            'elder': 'stage5-migration-fixture',
            'doseId': 'dose',
            'action': 'tomado',
          },
        ),
      );
      await old.database.execute('DROP INDEX pending_dose');
      await old.database.execute('ALTER TABLE operations DROP COLUMN kind');
      await old.database.execute(
        "CREATE UNIQUE INDEX pending_dose ON operations(elder,dose) WHERE status IN ('pending','rejected')",
      );
      await old.database.execute('PRAGMA user_version = 1');
      await old.close();
      final migrated = await EncryptedClinicalStore.open(
        'stage5-migration-fixture',
      );
      expect((await migrated.operations()).single.id, 'migration');
      await migrated.enqueue(
        const DoseOperation(
          actor: 'stage5-migration-fixture',
          id: 'snooze',
          data: {
            'elder': 'stage5-migration-fixture',
            'doseId': 'other-dose',
            'action': 'adiado',
            'snoozeNumber': 1,
          },
        ),
      );
      await migrated.enqueue(
        const DoseOperation(
          actor: 'stage5-migration-fixture',
          id: 'taken',
          data: {
            'elder': 'stage5-migration-fixture',
            'doseId': 'other-dose',
            'action': 'tomado',
          },
        ),
      );
      expect(await migrated.operations(), hasLength(3));
      await migrated.close();
    },
  );
  testWidgets('TTS pt-BR solicita fala generica com controle de audio', (
    tester,
  ) async {
    if (tester
        .binding
        .platformDispatcher
        .accessibilityFeatures
        .accessibleNavigation) {
      markTestSkipped('Leitor de tela ativo; voz do app nao deve competir.');
      return;
    }
    final voices = await FlutterTts().getVoices;
    final locales = voices is List
        ? voices
              .whereType<Map>()
              .map((v) => '${v['locale']}')
              .toSet()
              .take(20)
              .toList()
        : [];
    debugPrint(
      'TTS diagnostico: vozes=${voices is List ? voices.length : 0}; idiomas=$locales',
    );
    if (voices is List) {
      for (final v in voices.whereType<Map>().where(
        (v) =>
            '${v['locale']}'.toLowerCase().startsWith('pt') ||
            '${v['locale']}'.toLowerCase().startsWith('por'),
      )) {
        debugPrint(
          'TTS portugues: locale=${v['locale']}; rede=${v['network_required']}',
        );
      }
    }
    final found =
        voices is List &&
        voices.whereType<Map>().any(
          (v) =>
              '${v['locale']}'.replaceAll('_', '-').toLowerCase() == 'pt-br' &&
              ['0', 'false'].contains('${v['network_required']}'.toLowerCase()),
        );
    final compatibility = found
        ? null
        : await const MethodChannel('local.cuidarbem/audio_guard')
              .invokeMapMethod<String, dynamic>('checkPortugueseVoice');
    if (!found) {
      debugPrint(
        'TTS compatibilidade regional offline: ${compatibility?['ready']}; suporte=${compatibility?['support']}',
      );
    }
    if (!found && compatibility?['ready'] != true) {
      markTestSkipped(
        'Voz pt-BR offline nao instalada; requer configuracao manual.',
      );
      return;
    }
    final tts = TtsService();
    try {
      await tts.speak('CuidarBem. Este e um teste de voz, sem medicamento.');
      await tester.pump(const Duration(seconds: 2));
    } finally {
      await tts.stop();
    }
  });
  testWidgets(
    'CT-04/05/06/08 local: disparo nativo, reagendamento e tomada persistente',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SafeArea(
              child: Text(
                'Teste de lembretes CuidarBem. Autorize notificações se o Android solicitar.',
              ),
            ),
          ),
        ),
      );
      final notifications = NotificationService();
      await notifications.initialize();
      await notifications.requestNotifications();
      final caps = await notifications.capabilities();
      expect(
        caps.enabled,
        isTrue,
        reason:
            'Autorize notificações manualmente no celular e repita o teste.',
      );
      final local = await EncryptedClinicalStore.open('stage5-native-fixture');
      // Somente esta conta local de fixture; nenhum usuário real é alterado.
      await local.database.delete('operations');
      await local.database.delete('cache');
      final at = DateTime.now().toUtc().add(const Duration(seconds: 15));
      final snapshot = ClinicalSnapshot(
        medications: [],
        doses: [
          {
            'id': 'stage5-dose',
            'status': 'pendente',
            'horario_previsto': at.toIso8601String(),
          },
        ],
        receivedAt: DateTime.now().toUtc(),
      );
      final coordinator = AlarmCoordinator(notifications);
      await coordinator.reconcile('stage5-native-fixture', local, snapshot);
      final registry = await local.read('alarm_registry');
      final entry = registry!['stage5-dose'] as Map;
      final id = entry['id'] as int;
      expect(
        (await notifications.plugin.pendingNotificationRequests()).any(
          (n) => n.id == id,
        ),
        isTrue,
      );
      var delivered = false;
      for (var n = 0; n < 120; n++) {
        await tester.pump(const Duration(seconds: 1));
        if ((await notifications.plugin.getActiveNotifications()).any(
          (v) => v.id == id,
        )) {
          delivered = true;
          break;
        }
      }
      expect(
        delivered,
        isTrue,
        reason: 'Disparo não observado em 120 segundos; precisão/energia exigem inspeção.',
      );
      final operation = DoseOperation(
        actor: 'stage5-native-fixture',
        id: 'stage5-snooze',
        data: {
          'elder': 'stage5-native-fixture',
          'doseId': 'stage5-dose',
          'opId': 'stage5-snooze',
          'action': 'adiado',
          'snoozeNumber': 1,
          'declaredAt': DateTime.now().toUtc().toIso8601String(),
          'reason': '',
        },
      );
      await local.enqueue(operation);
      await coordinator.reconcile('stage5-native-fixture', local, snapshot);
      expect(
        (await notifications.plugin.pendingNotificationRequests()).any(
          (n) => n.id == id,
        ),
        isTrue,
      );
      expect(
        (await notifications.plugin.getActiveNotifications()).any(
          (n) => n.id == id,
        ),
        isFalse,
      );
      await local.close();
      final reopened = await EncryptedClinicalStore.open(
        'stage5-native-fixture',
      );
      expect((await reopened.operations()).single.data['action'], 'adiado');
      await reopened.enqueue(
        DoseOperation(
          actor: 'stage5-native-fixture',
          id: 'stage5-taken',
          data: {
            'elder': 'stage5-native-fixture',
            'doseId': 'stage5-dose',
            'action': 'tomado',
          },
        ),
      );
      await coordinator.reconcile('stage5-native-fixture', reopened, snapshot);
      expect(
        (await notifications.plugin.pendingNotificationRequests()).any(
          (n) => n.id == id,
        ),
        isFalse,
      );
      await reopened.close();
    },
  );
}
