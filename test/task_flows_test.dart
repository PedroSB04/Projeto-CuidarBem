import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/stock_movement_screen.dart';
import 'package:cuidarbem/views/dose_confirmation_screen.dart';
import 'package:cuidarbem/views/dose_details_screen.dart';
import 'package:cuidarbem/views/ui_components.dart';
import 'package:cuidarbem/models/clinical_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const medication = {
  'nome_remedio': 'Medicamento de teste',
  'estoque_milesimos': 10000,
  'unidade_estoque': 'comprimido',
};
const dose = {
  'id': 'dose',
  'nome_remedio': 'Medicamento de teste',
  'dosagem': 'Conforme receita',
  'horario_local': '2026-11-30 08:00',
  'fuso': 'America/Sao_Paulo',
  'status': 'pendente',
};

Future<void> tapVisible(WidgetTester tester, String label) async {
  // Como os botões visíveis de rolagem, encerra a edição antes de navegar.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final text = find.text(label);
  final button = find.ancestor(
    of: text,
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  await tester.ensureVisible(button.first);
  await tester.pumpAndSettle();
  var target = tester.getRect(button.first);
  final viewport = find.byType(SingleChildScrollView);
  if (viewport.evaluate().isNotEmpty) {
    target = target.intersect(tester.getRect(viewport.last));
  }
  expect(target.isEmpty, isFalse);
  await tester.tapAt(target.center);
  await tester.pumpAndSettle();
}

void main() {
  for (final stock in [true, false]) {
    testWidgets(
      'cancelar ${stock ? 'estoque' : 'dose'} retorna sem solicitar registro',
      (tester) async {
        var returned = false;
        Object? result;
        await tester.pumpWidget(
          MaterialApp(
            theme: cuidarBemTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: FilledButton(
                  onPressed: () async {
                    result = await Navigator.push<Object>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => stock
                            ? const StockMovementScreen(medication: medication)
                            : const DoseConfirmationScreen(
                                dose: dose,
                                taken: true,
                                caregiver: false,
                              ),
                      ),
                    );
                    returned = true;
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );
        await tapVisible(tester, 'Abrir');
        await tapVisible(
          tester,
          stock ? 'Cancelar sem alterar' : 'Cancelar sem registrar',
        );
        expect(returned, isTrue);
        expect(result, isNull);
      },
    );
  }
  for (final scale in [1.0, 4.0]) {
    for (final adding in [true, false]) {
      testWidgets(
        'estoque $adding fonte $scale revisa saldo e retorna delta exato',
        (tester) async {
          StockChange? result;
          tester.view.physicalSize = const Size(360, 720);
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
              home: Builder(
                builder: (context) => Scaffold(
                  body: FilledButton(
                    onPressed: () async {
                      result = await Navigator.push<StockChange>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const StockMovementScreen(medication: medication),
                        ),
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          );
          await tapVisible(tester, 'Abrir');
          if (!adding) await tapVisible(tester, 'Retirar unidades');
          await tester.ensureVisible(find.byType(TextField).first);
          await tester.enterText(find.byType(TextField).first, '2,5');
          await tester.ensureVisible(find.byType(TextField).last);
          await tester.enterText(
            find.byType(TextField).last,
            'Conferência de teste',
          );
          await tapVisible(tester, 'Revisar alteração');
          expect(
            find.text('Saldo previsto: ${adding ? '12,5' : '7,5'} comprimido'),
            findsOneWidget,
          );
          expect(result, isNull);
          await tapVisible(tester, 'Corrigir informações');
          expect(find.text('2,5'), findsOneWidget);
          await tapVisible(tester, 'Revisar alteração');
          await tapVisible(tester, 'Confirmar alteração');
          expect(result?.delta, adding ? 2500 : -2500);
          expect(result?.reason, 'Conferência de teste');
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('estoque recusa zero, negativo e retirada superior ao saldo', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: cuidarBemTheme(),
        home: const StockMovementScreen(medication: medication),
      ),
    );
    for (final value in ['0', '-1']) {
      await tester.ensureVisible(find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, value);
      await tapVisible(tester, 'Revisar alteração');
      expect(find.text('Confirmar alteração'), findsNothing);
    }
    await tapVisible(tester, 'Retirar unidades');
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, '11');
    await tapVisible(tester, 'Revisar alteração');
    expect(
      find.textContaining('A retirada não pode ser maior'),
      findsOneWidget,
    );
  });
  for (final taken in [true, false]) {
    for (final scale in [1.0, 4.0]) {
      testWidgets(
        'dose $taken fonte $scale exige autoria e mostra contexto antes de confirmar',
        (tester) async {
          String? result;
          await tester.pumpWidget(
            MaterialApp(
              theme: cuidarBemTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: FilledButton(
                    onPressed: () async {
                      result = await Navigator.push<String>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DoseConfirmationScreen(
                            dose: dose,
                            taken: taken,
                            caregiver: true,
                          ),
                        ),
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          );
          await tapVisible(tester, 'Abrir');
          expect(find.text('30/11/2026 às 08:00'), findsOneWidget);
          final label = taken
              ? 'Confirmar: dose tomada'
              : 'Confirmar: não foi tomada';
          await tapVisible(tester, label);
          expect(result, isNull);
          expect(find.text('Informe o motivo para continuar.'), findsOneWidget);
          await tester.ensureVisible(find.byType(TextField));
          await tester.enterText(
            find.byType(TextField),
            'Acompanhamento de teste',
          );
          await tapVisible(tester, label);
          expect(result, 'Acompanhamento de teste');
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  test('estado local nao se confunde com tomada confirmada', () {
    final op = DoseOperation(
      actor: 'elder',
      id: 'op',
      data: {'elder': 'elder', 'doseId': 'dose', 'action': 'tomado'},
    );
    expect(doseProgress(dose, [op]), contains('aguardando envio'));
    expect(
      doseProgress(dose, [op.withStatus(OperationStatus.rejected)]),
      contains('não aceito'),
    );
    expect(
      doseProgress({...dose, 'status': 'tomado'}, []),
      'Tomada confirmada',
    );
    expect(doseProgress({...dose, 'status': 'ignorado'}, []), 'Não tomada');
    expect(friendlyDateTime('2026-11-30 08:00'), '30/11/2026 às 08:00');
  });
}
