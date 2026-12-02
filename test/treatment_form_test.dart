import 'package:cuidarbem/services/clinical_service.dart';
import 'package:cuidarbem/application/dose_sync.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/treatment_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FormService implements ClinicalService {
  FormService({this.failure});
  final String? failure;
  int attempts = 0;
  Map<String, dynamic>? saved;
  @override
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    attempts++;
    if (failure != null) throw ClinicalFailure(failure!);
    saved = data;
    return {'avisos_fuso': []};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('cadastro vazio destaca campos e nao envia ao servidor', (
    tester,
  ) async {
    final service = FormService();
    await tester.pumpWidget(
      MaterialApp(
        theme: cuidarBemTheme(),
        home: TreatmentForm(elder: 'elder', service: service),
      ),
    );
    final save = find.text('Salvar tratamento');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(service.attempts, 0);
    expect(
      find.text('Revise os campos destacados acima antes de salvar.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  for (final code in ['unavailable', 'permission-denied', 'internal']) {
    testWidgets('falha $code preserva formulario e nao repete envio', (
      tester,
    ) async {
      final service = FormService(failure: code);
      await tester.pumpWidget(
        MaterialApp(
          theme: cuidarBemTheme(),
          home: TreatmentForm(
            elder: 'elder',
            service: service,
            medication: {
              'id': 'med',
              'versao': 1,
              'nome_remedio': 'Receita teste',
              'dosagem': 'conforme receita',
              'unidade_estoque': 'comprimido',
              'consumo_milesimos': 1000,
              'estoque_minimo_milesimos': 0,
              'horarios': ['08:00'],
              'dias': [1],
              'inicio': '2026-11-30',
              'fim': '2026-12-04',
              'fuso': 'America/Sao_Paulo',
            },
          ),
        ),
      );
      final save = find.text('Salvar tratamento');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(service.attempts, 1);
      expect(
        find.textContaining(
          code == 'permission-denied'
              ? 'Você não tem acesso'
              : 'Não foi possível confirmar o salvamento',
        ),
        findsOneWidget,
      );
      expect(find.text('Início: 30/11/2026'), findsOneWidget);
      expect(find.text('Receita teste'), findsOneWidget);
      expect(find.textContaining('Falha do serviço'), findsNothing);
      expect(find.textContaining('($code)'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'edicao envia versao, preserva unidade e separa dosagem do consumo',
    (tester) async {
      final service = FormService();
      await tester.pumpWidget(
        MaterialApp(
          theme: cuidarBemTheme(),
          home: TreatmentForm(
            elder: 'elder',
            service: service,
            medication: {
              'id': 'med',
              'versao': 3,
              'nome_remedio': 'Receita teste',
              'dosagem': 'Meio comprimido da receita',
              'unidade_estoque': 'comprimido',
              'consumo_milesimos': 500,
              'estoque_minimo_milesimos': 1000,
              'horarios': ['08:00'],
              'dias': [1, 3, 5],
              'inicio': '2026-11-29',
              'fim': null,
              'fuso': 'America/Sao_Paulo',
            },
          ),
        ),
      );
      final field = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.labelText ==
                  'Unidade do estoque (ex.: comprimido, mL)',
        ),
      );
      expect(field.enabled, isFalse);
      final button = find.text('Salvar tratamento');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(service.saved?['expectedVersion'], 3);
      final data = service.saved!['treatment'] as Map<String, dynamic>;
      expect(data['consumo_milesimos'], 500);
      expect(data['estoque_inicial_milesimos'], 0);
      expect(data['dosagem'], 'Meio comprimido da receita');
      expect(data['horarios'], ['08:00']);
      expect(data['dias'], [1, 3, 5]);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('formulario fonte ampliada tem navegacao visivel e alvos de 56', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: cuidarBemTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(4)),
          child: child!,
        ),
        home: TreatmentForm(elder: 'elder', service: FormService()),
      ),
    );
    expect(find.byTooltip('Rolar para baixo'), findsOneWidget);
    final button = find.text('Salvar tratamento');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(
      tester
          .getSize(
            find.ancestor(of: button, matching: find.byType(FilledButton)),
          )
          .height,
      greaterThanOrEqualTo(56),
    );
    expect(tester.takeException(), isNull);
  });
}
