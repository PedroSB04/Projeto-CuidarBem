import 'package:cuidarbem/models/care_summary.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/accessible_scroll_view.dart';
import 'package:cuidarbem/views/cuidador/care_overview_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('recebimento exatamente no limite e classificado como apos o prazo', () {
    final scheduled = DateTime.utc(2026, 11, 30, 10);
    final result = CareSummary.calculate(
      [
        {
          'horario_previsto': scheduled,
          'status': 'tomado',
          'recebido_em': scheduled.add(const Duration(minutes: 30)),
        },
      ],
      [],
      0,
      scheduled.add(const Duration(hours: 1)),
    );
    expect(result.onTime, 0);
    expect(result.lateTaken, 1);
  });
  final now = DateTime.utc(2026, 11, 30, 12);
  Map<String, dynamic> dose(
    String status, {
    int hours = -1,
    bool cancelled = false,
    int receivedMinutes = 10,
  }) {
    final scheduled = now.add(Duration(hours: hours));
    return {
      'horario_previsto': scheduled,
      'recebido_em': scheduled.add(Duration(minutes: receivedMinutes)),
      'cancelado': cancelled,
      'status': status,
    };
  }

  test('adesao usa doses vencidas da janela, exclui canceladas/futuras e nunca divide por zero', () {
    final values = [
      dose('tomado'),
      dose('tomado', receivedMinutes: 40),
      dose('ignorado'),
      dose('atrasado'),
      dose('pendente'),
      dose('tomado', cancelled: true),
      dose('tomado', hours: 1),
      dose('tomado', hours: -169),
    ];
    final result = CareSummary.calculate(
      values,
      [
        {'ativo': true, 'estoque_baixo': true},
        {'ativo': false, 'estoque_baixo': true},
      ],
      3,
      now,
    );
    expect(result.total, 5);
    expect(result.taken, 2);
    expect(result.adherence, 40);
    expect(result.onTime, 1);
    expect(result.lateTaken, 1);
    expect(result.ignored, 1);
    expect(result.waiting, 2);
    expect(result.lowStock, 1);
    expect(result.alerts, 3);
    expect(CareSummary.calculate([], [], 0, now).adherence, isNull);
  });
  test(
    'prazo adiado e recebimento desconhecido sao apresentados separadamente',
    () {
      final d = dose('tomado', receivedMinutes: 45);
      d['adiado_ate'] = (d['horario_previsto'] as DateTime).add(
        const Duration(minutes: 40),
      );
      final unknown = {...dose('tomado'), 'recebido_em': null};
      final result = CareSummary.calculate([d, unknown], [], 0, now);
      expect(result.onTime, 1);
      expect(result.lateTaken, 0);
      expect(result.unknownTime, 1);
    },
  );
  for (final scale in [1.0, 4.0]) {
    testWidgets('resumo fonte $scale preserva denominador e avisos', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final summary = CareSummary.calculate(
        [dose('tomado'), dose('atrasado')],
        [],
        1,
        now,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: cuidarBemTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: AccessibleScrollView(
              child: CareOverviewCard(stream: Stream.value(summary)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1 de 2 doses confirmadas'), findsOneWidget);
      expect(find.textContaining('Últimas 168 horas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('falha do servidor nao vira resumo zerado', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: cuidarBemTheme(),
        home: Scaffold(
          body: CareOverviewCard(stream: Stream.error(StateError('fixture'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Não foi possível atualizar o resumo'),
      findsOneWidget,
    );
    expect(find.textContaining('0 doses'), findsNothing);
  });
}
