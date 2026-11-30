import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/accessible_scroll_view.dart';
import 'package:cuidarbem/views/idoso/dose_action_buttons.dart';

void main() {
  for (final scale in [1.0, 4.0]) {
    testWidgets('acoes da dose fonte $scale preservam rotulos e toque', (
      tester,
    ) async {
      var taken = 0, snoozed = 0;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semantics = tester.ensureSemantics();
      try {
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
                child: DoseActionButtons(
                  description: 'Medicamento de teste às 08h',
                  onTaken: () => taken++,
                  onSnooze: () => snoozed++,
                ),
              ),
            ),
          ),
        );
        final take = find.text('JÁ TOMEI');
        await tester.ensureVisible(take);
        await tester.pumpAndSettle();
        await tester.tap(take);
        expect(taken, 1);
        expect(
          find.bySemanticsLabel(
            'Confirmar tomada de Medicamento de teste às 08h',
          ),
          findsOneWidget,
        );
        final snooze = find.text('LEMBRAR EM 15 MINUTOS');
        await tester.ensureVisible(snooze);
        await tester.pumpAndSettle();
        await tester.tap(snooze);
        expect(snoozed, 1);
        expect(
          tester.getSize(find.byType(OutlinedButton)).height,
          greaterThanOrEqualTo(56),
        );
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });
  }
}
