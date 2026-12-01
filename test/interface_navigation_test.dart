import 'package:cuidarbem/models/usuario_model.dart';
import 'package:cuidarbem/views/links_screen.dart';
import 'package:cuidarbem/views/accessible_scroll_view.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/treatment_schedule_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'session_test.dart' show LinksFake;

void main() {
  testWidgets(
    'barra inferior oferece inicio adicionar e conta sem pilha de menus',
    (tester) async {
      tester.view.physicalSize = const Size(412, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: cuidarBemTheme(),
          home: LinksScreen(
            user: const UsuarioModel(
              id: 'fixture',
              nome: 'Teste',
              perfil: 'Cuidador',
            ),
            repository: LinksFake(),
            title: 'Pessoas que acompanho',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      await tester.tap(find.text('Conta'));
      await tester.pumpAndSettle();
      expect(find.text('Sincronização e registros'), findsOneWidget);
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();
      expect(find.text('Vincular por código'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final scale in [1.0, 4.0]) {
    for (final role in ['Idoso', 'Cuidador']) {
      testWidgets(
        'navegacao $role fonte $scale preserva vinculos e separa cadastro',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: cuidarBemTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: LinksScreen(
                user: UsuarioModel(id: 'fixture', nome: 'Teste', perfil: role),
                repository: LinksFake(),
                title: 'Acompanhamento',
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Nenhum vínculo cadastrado.'), findsOneWidget);
          expect(find.text('Código'), findsNothing);
          final add = find.text('Adicionar pessoa');
          await tester.ensureVisible(add);
          await tester.pumpAndSettle();
          await tester.tap(add);
          await tester.pumpAndSettle();
          expect(
            find.text(
              role == 'Idoso'
                  ? 'Gerar convite para cuidador'
                  : 'Vincular por código',
            ),
            findsOneWidget,
          );
          expect(find.text('Nenhum vínculo cadastrado.'), findsNothing);
          final account = find.text('Minha conta e sincronização');
          final accountButton = find.ancestor(
            of: account,
            matching: find.byType(FilledButton),
          );
          await tester.ensureVisible(accountButton);
          await tester.pumpAndSettle();
          // Com fonte 4, o centro do texto pode ficar além da área visível.
          // A parte superior do botão continua acionável pelo usuário.
          await tester.tapAt(
            tester.getTopLeft(accountButton) + const Offset(20, 20),
          );
          await tester.pumpAndSettle();
          expect(find.text('Sincronização e registros'), findsOneWidget);
          expect(find.text('Sair da conta'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('dias e calendario mantem o contrato ISO ao editar', (
    tester,
  ) async {
    final fields = {
      for (final key in ['inicio', 'fim', 'dias', 'horarios'])
        key: TextEditingController(),
    };
    fields['inicio']!.text = '2026-12-04';
    fields['fim']!.text = '2027-01-04';
    fields['dias']!.text = '1,3,5';
    fields['horarios']!.text = '06:30,18:30';
    await tester.pumpWidget(
      MaterialApp(
        theme: cuidarBemTheme(),
        home: Scaffold(
          body: AccessibleScrollView(
            child: TreatmentScheduleEditor(fields: fields, busy: false),
          ),
        ),
      ),
    );
    expect(find.text('Início: 04/12/2026'), findsOneWidget);
    await tester.ensureVisible(find.text('Terça-feira'));
    await tester.tap(find.text('Terça-feira'));
    await tester.pumpAndSettle();
    expect(fields['dias']!.text, '1,2,3,5');
    await tester.ensureVisible(find.text('Remover horário 06:30'));
    await tester.tap(find.text('Remover horário 06:30'));
    await tester.pumpAndSettle();
    expect(fields['horarios']!.text, '18:30');
    final date = find.text('Início: 04/12/2026');
    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(fields['inicio']!.text, '2026-12-04');
    await tester.ensureVisible(find.text('Deixar sem data de término'));
    await tester.tap(find.text('Deixar sem data de término'));
    await tester.pumpAndSettle();
    expect(fields['fim']!.text, '');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    for (final controller in fields.values) {
      controller.dispose();
    }
  });
}
