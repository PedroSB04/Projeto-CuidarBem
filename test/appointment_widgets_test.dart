import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cuidarbem/views/appointment_form.dart';
import 'package:cuidarbem/views/cuidador/agenda_consultas.dart';
import 'package:cuidarbem/views/app_theme.dart';

import 'appointment_test.dart' show AgendaRepositoryFake, appointment;
import 'dose_sync_test.dart' show MemoryStore;

Widget app(Widget child, {double scale = 1}) => MaterialApp(
  theme: cuidarBemTheme(),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
    child: child,
  ),
);
Future<void> press(WidgetTester t, String text) async {
  final target = find.text(text).last;
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('cadastro vazio valida campos sem enviar e preserva formulário', (
    t,
  ) async {
    final repo = AgendaRepositoryFake();
    await t.pumpWidget(
      app(AppointmentForm(repository: repo, elder: 'elder', actor: 'care')),
    );
    await press(t, 'Salvar compromisso');
    expect(find.text('Preencha este campo.'), findsNWidgets(2));
    expect(repo.saved, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'cadastro bloqueia duplo toque e repete mesmo opId após falha de resposta',
    (t) async {
      final repo = AgendaRepositoryFake()
        ..failure = 'unavailable'
        ..gate = Completer<void>();
      await t.pumpWidget(
        app(AppointmentForm(repository: repo, elder: 'elder', actor: 'care')),
      );
      await t.enterText(find.byType(TextFormField).at(0), 'Consulta fictícia');
      await t.enterText(find.byType(TextFormField).at(1), 'Local fictício');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      await press(t, 'Salvar compromisso');
      expect(repo.saved, hasLength(1));
      expect(find.text('Salvando…'), findsOneWidget);
      await press(t, 'Salvando…');
      expect(repo.saved, hasLength(1));
      repo.gate!.complete();
      await t.pumpAndSettle();
      final operation = repo.saved.single['opId'];
      repo.gate = null;
      await press(t, 'Salvar compromisso');
      expect(repo.saved, hasLength(2));
      expect(repo.saved.last['opId'], operation);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'idoso vê jejum e não recebe ações de edição; fonte ampliada sem overflow',
    (t) async {
      final repo = AgendaRepositoryFake()
        ..currentActor = 'elder'
        ..items = [
          appointment(
            at: DateTime.now().toUtc().add(const Duration(days: 3)),
            fasting: true,
          ),
        ];
      await t.pumpWidget(
        app(
          AgendaConsultas(
            repository: repo,
            actor: 'elder',
            elder: 'elder',
            canManage: false,
            store: MemoryStore(),
          ),
          scale: 4,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Novo compromisso'), findsNothing);
      expect(find.text('Editar compromisso'), findsNothing);
      expect(find.textContaining('Orientação recebida'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    },
  );
  testWidgets('cancelar diálogo de cancelamento não envia operação', (t) async {
    final repo = AgendaRepositoryFake()
      ..items = [
        appointment(at: DateTime.now().toUtc().add(const Duration(days: 3))),
      ];
    await t.pumpWidget(
      app(
        AgendaConsultas(
          repository: repo,
          actor: 'care',
          elder: 'elder',
          canManage: true,
          store: MemoryStore(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await press(t, 'Cancelar compromisso');
    await press(t, 'Manter compromisso');
    expect(repo.canceled, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
  });
}
