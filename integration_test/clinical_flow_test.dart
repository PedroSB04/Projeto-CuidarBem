import 'dart:convert';
import 'dart:io';

import 'package:cuidarbem/application/dose_sync.dart';
import 'package:cuidarbem/application/session_cubit.dart';
import 'package:cuidarbem/models/clinical_models.dart';
import 'package:cuidarbem/services/clinical_store.dart';
import 'package:cuidarbem/services/clinical_service.dart';
import 'package:cuidarbem/services/firebase_bootstrap.dart';
import 'package:cuidarbem/services/firebase_environment.dart';
import 'package:cuidarbem/services/firestore_service.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/clinical_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as sql;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'CT-03/05/08 Android: criptografia, reabertura, transporte offline e dois cuidadores',
    (tester) async {
      expect(useFirebaseEmulators, isTrue);
      await FirebaseBootstrap(const FirebaseConfiguration()).initialize();
      final app = applicationFirebaseApp;
      final auth = FirebaseAuth.instanceFor(app: app);
      final db = FirebaseFirestore.instanceFor(app: app);
      final functions = FirebaseFunctions.instanceFor(app: app);
      await auth.signInWithEmailAndPassword(
        email: 'ct4-elder@example.test',
        password: 'Local-Fixture-Only-1234!',
      );
      final service = ClinicalService(auth, db, functions);
      final initial = await service.fetch('ct4-elder');
      expect(initial.medications.single['estoque_milesimos'], 2000);
      final dose = initial.doses.first;
      var local = await EncryptedClinicalStore.open('ct4-elder');
      // A conta ct4-elder é exclusiva de fixtures no projeto demo.
      await local.database.delete('operations');
      await local.database.delete('cache');
      await local.write('elder:ct4-elder', initial.toMap());
      await local.write('profile', {'tipo_perfil': 'Idoso'});
      // Interrupção real do transporte do SDK para um endpoint loopback fechado.
      // Não altera Wi-Fi, modo avião, permissões ou configurações do celular.
      functions.useFunctionsEmulator(
        '127.0.0.1',
        5999,
        automaticHostMapping: false,
      );
      await db.disableNetwork();
      final offlineSession = ClinicalSession(service);
      await tester.pumpWidget(
        MaterialApp(
          theme: cuidarBemTheme(),
          home: ClinicalScreen(
            session: offlineSession,
            actor: 'ct4-elder',
            elder: 'ct4-elder',
            canManage: false,
          ),
        ),
      );
      final take = find.text('Ver dose').first;
      for (var n = 0; n < 300 && take.evaluate().isEmpty; n++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(take, findsOneWidget);
      await tester.ensureVisible(take);
      await tester.pumpAndSettle();
      await tester.tap(take);
      await tester.pumpAndSettle();
      for (
        var n = 0;
        n < 300 && find.text('JÁ TOMEI').evaluate().isEmpty;
        n++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.ensureVisible(find.text('JÁ TOMEI'));
      await tester.tap(find.text('JÁ TOMEI'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Confirmar: dose tomada'));
      await tester.tap(find.text('Confirmar: dose tomada'));
      await tester.pumpAndSettle();
      for (var n = 0; n < 100 && (await local.operations()).isEmpty; n++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final op = (await local.operations()).single;
      final opId = op.id;
      expect(op.data['action'], 'tomado');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await offlineSession.dispose();
      local = await EncryptedClinicalStore.open('ct4-elder');
      await DoseSync('ct4-elder', local, service).sync();
      expect((await local.operations()).last.status, OperationStatus.pending);
      final path = local.database.path;
      await local.close();
      final header = await File(path)
          .openRead(0, 16)
          .fold<List<int>>([], (a, b) => a..addAll(b));
      expect(
        utf8.decode(header, allowMalformed: true),
        isNot(startsWith('SQLite format 3')),
      );
      await expectLater(
        sql.openDatabase(
          path,
          password: 'wrong-key-local-test',
          readOnly: true,
          singleInstance: false,
        ),
        throwsA(isA<sql.DatabaseException>()),
      );
      local = await EncryptedClinicalStore.open('ct4-elder');
      expect((await local.operations()).last.id, opId);
      expect(await local.read('elder:ct4-elder'), isNotNull);
      final other = await EncryptedClinicalStore.open('ct4-care1');
      expect(await other.read('elder:ct4-elder'), isNull);
      expect(await other.operations(), isEmpty);
      await expectLater(other.enqueue(op), throwsStateError);
      await other.close();
      // Logout precisa preservar o registro pendente.
      final session = ClinicalSession(service);
      await expectLater(
        session.beforeLogout('ct4-elder'),
        throwsA(isA<SafeFailure>()),
      );
      functions.useFunctionsEmulator(
        '127.0.0.1',
        5001,
        automaticHostMapping: false,
      );
      await db.enableNetwork();
      final observers = <FirebaseApp>[];
      final receipts = <Future<QuerySnapshot<Map<String, dynamic>>>>[];
      for (var n = 1; n <= 2; n++) {
        final secondary = await Firebase.initializeApp(
          name: 'ct4-care$n',
          demoProjectId: 'demo-cuidarbem',
        );
        observers.add(secondary);
        final a = FirebaseAuth.instanceFor(app: secondary);
        final f = FirebaseFirestore.instanceFor(app: secondary);
        await a.useAuthEmulator('127.0.0.1', 9099, automaticHostMapping: false);
        f.settings = const Settings(persistenceEnabled: false);
        f.useFirestoreEmulator('127.0.0.1', 8080, automaticHostMapping: false);
        await a.signInWithEmailAndPassword(
          email: 'ct4-care$n@example.test',
          password: 'Local-Fixture-Only-1234!',
        );
        receipts.add(
          f
              .collection('idosos/ct4-elder/registros_doses')
              .where('id_registro', isEqualTo: dose['id'])
              .snapshots()
              .firstWhere(
                (s) =>
                    !s.metadata.isFromCache &&
                    s.docs.any((d) => d.data()['status'] == 'tomado'),
              )
              .timeout(const Duration(seconds: 30)),
        );
      }
      final sync = DoseSync('ct4-elder', local, service);
      await sync.sync();
      await sync.sync();
      await Future.wait(receipts);
      expect((await local.operations()).last.status, OperationStatus.processed);
      expect(
        (await service.fetch('ct4-elder'))
            .medications
            .single['estoque_milesimos'],
        1500,
      );
      // Outro opId para a mesma dose também não provoca baixa repetida.
      await service.confirm({...op.data, 'opId': operationId()});
      expect(
        (await service.fetch('ct4-elder'))
            .medications
            .single['estoque_milesimos'],
        1500,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: cuidarBemTheme(),
          home: ClinicalScreen(
            session: session,
            actor: 'ct4-elder',
            elder: 'ct4-elder',
            canManage: false,
          ),
        ),
      );
      for (
        var i = 0;
        i < 100 &&
            find.text('Medicamentos').evaluate().isEmpty &&
            find.text('Remédios').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final medications = find.text('Remédios').evaluate().isNotEmpty
          ? find.text('Remédios')
          : find.text('Medicamentos');
      await tester.ensureVisible(medications.first);
      await tester.tap(medications.first);
      for (
        var i = 0;
        i < 100 && find.textContaining('Disponível: 1,5').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Disponível: 1,5'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await session.dispose();
      await local.close();
      for (final secondary in observers) {
        await FirebaseAuth.instanceFor(app: secondary).signOut();
        await secondary.delete();
      }
      await auth.signOut();
    },
  );
}
