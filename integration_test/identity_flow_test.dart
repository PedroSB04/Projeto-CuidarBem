import 'dart:convert';
import 'dart:io';

import 'package:cuidarbem/main.dart' as app;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cuidarbem/services/firebase_environment.dart';
import 'package:cuidarbem/views/session_screen.dart';
import 'package:cuidarbem/application/bootstrap_cubit.dart';
import 'package:cuidarbem/views/bootstrap_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'CT-01/02 local: cadastro, verificacao, perfis, convite e revogacao no Android USB',
    (tester) async {
      expect(
        const bool.fromEnvironment('USE_FIREBASE_EMULATORS'),
        isTrue,
        reason: 'Teste exclusivo dos servidores locais.',
      );
      app.main();
      Future<void> waitFor(Finder finder) async {
        for (var i = 0; i < 300; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byType(CuidarBemApp).evaluate().isNotEmpty) {
            final bootstrap = tester
                .element(find.byType(CuidarBemApp))
                .read<BootstrapCubit>();
            if (bootstrap.state == BootstrapStatus.failed) {
              fail('Inicializacao falhou: ${bootstrap.failureCode}');
            }
          }
          if (finder.evaluate().isNotEmpty) return;
        }
        fail('Etapa da interface nao foi observada no prazo.');
      }

      Future<void> tap(String label) async {
        final finder = find.text(label).last;
        await waitFor(finder);
        await waitFor(
          find.ancestor(
            of: finder,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is ButtonStyleButton && widget.onPressed != null,
            ),
          ),
        );
        await tester.ensureVisible(finder);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(finder);
        await tester.pump();
      }

      Future<void> enter(String label, String value) async {
        final finder = find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.labelText == label,
        );
        await waitFor(finder);
        await tester.ensureVisible(finder);
        await tester.enterText(finder, value);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
      }

      final suffix = DateTime.now().microsecondsSinceEpoch;
      Future<String> actionCode(String email, String type) async {
        final http = HttpClient();
        try {
          for (var attempt = 0; attempt < 30; attempt++) {
            final request = await http.getUrl(
              Uri.parse(
                'http://127.0.0.1:9099/emulator/v1/projects/demo-cuidarbem/oobCodes',
              ),
            );
            final response = await request.close();
            expect(response.statusCode, 200);
            final data = jsonDecode(
              await response.transform(utf8.decoder).join(),
            ) as Map<String, dynamic>;
            final matches = (data['oobCodes'] as List)
                .cast<Map<String, dynamic>>()
                .where(
                  (code) =>
                      code['email'] == email && code['requestType'] == type,
                )
                .toList();
            if (matches.isNotEmpty) return matches.last['oobCode'] as String;
            await tester.pump(const Duration(milliseconds: 200));
          }
          throw StateError('Mensagem de teste nao disponivel.');
        } finally {
          http.close(force: true);
        }
      }

      Future<void> account(String role) async {
        final email = '${role.toLowerCase()}-$suffix@example.test';
        await tap('Criar uma conta');
        await enter('E-mail', email);
        await enter('Senha', 'Fixture-Only-1234!');
        await tap('Cadastrar');
        await waitFor(find.text('Verifique seu e-mail'));
        await FirebaseAuth.instanceFor(app: applicationFirebaseApp)
            .applyActionCode(await actionCode(email, 'VERIFY_EMAIL'));
        await tap('Já verifiquei meu e-mail');
        await waitFor(find.text('Complete seu cadastro'));
        await enter('Nome', 'Fixture $role');
        if (role == 'Cuidador') await tap('Cuidador');
        await tap('Confirmar perfil');
        await waitFor(
          find.text(
            role == 'Idoso' ? 'Meu acompanhamento' : 'Pessoas que acompanho',
          ),
        );
      }

      await waitFor(find.byType(SessionScreen));
      await FirebaseAuth.instanceFor(app: applicationFirebaseApp).signOut();
      addTearDown(
        () => FirebaseAuth.instanceFor(app: applicationFirebaseApp).signOut(),
      );
      await waitFor(find.text('Entrar'));
      await account('Idoso');
      await tap('Adicionar');
      await tap('Gerar convite para cuidador');
      final invitationFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Text && (widget.data?.startsWith('Convite: ') ?? false),
      );
      await waitFor(invitationFinder);
      final invitation = tester
          .widget<Text>(invitationFinder)
          .data!
          .substring(9);
      expect(invitation.length, 6);
      await tap('Conta');
      await tap('Sair da conta');
      await waitFor(find.text('Entrar'));
      await account('Cuidador');
      await tap('Adicionar');
      await enter('Código', invitation);
      await tap('Vincular por código');
      await waitFor(find.text('Vínculo confirmado pelo servidor.'));
      await tap('Início');
      await tap('Remover vínculo');
      await tap('Revogar');
      await waitFor(find.textContaining('Revogado'));
      await tap('Conta');
      await tap('Sair da conta');
      await waitFor(find.text('Entrar'));
      final caregiverEmail = 'cuidador-$suffix@example.test';
      await enter('E-mail', caregiverEmail);
      await tap('Recuperar senha');
      await waitFor(find.textContaining('Se houver uma conta com esse e-mail'));
      await FirebaseAuth.instanceFor(app: applicationFirebaseApp)
          .confirmPasswordReset(
            code: await actionCode(caregiverEmail, 'PASSWORD_RESET'),
            newPassword: 'Changed-Fixture-1234!',
          );
      await enter('Senha', 'Changed-Fixture-1234!');
      await tap('Entrar');
      await waitFor(find.text('Pessoas que acompanho'));
      await tap('Conta');
      await tap('Sair da conta');
      await waitFor(find.text('Entrar'));
    },
  );
}
