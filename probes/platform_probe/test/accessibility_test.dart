import 'package:cuidarbem_platform_probe/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_probe_services.dart';

void main() {
  for (final scale in [1.0, 2.0, 3.2, 4.0]) {
    testWidgets(
      'diagnóstico sem overflow nas três páginas, escala $scale e tela 320x640',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(ProbeApp(services: FakeProbeServices()));
        await tester.pumpAndSettle();
        for (var page = 0; page < 3; page++) {
          expect(tester.takeException(), isNull);
          final buttons = find.byType(FilledButton);
          for (final button in buttons.evaluate()) {
            final size = tester.getSize(find.byWidget(button.widget));
            expect(size.width, greaterThanOrEqualTo(56));
            expect(size.height, greaterThanOrEqualTo(56));
          }
          if (page < 2) {
            await tester.tap(find.widgetWithText(FilledButton, 'Próxima'));
            await tester.pumpAndSettle();
          }
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('botão de agendar possui rótulo e ação semântica', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(ProbeApp(services: FakeProbeServices()));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(
        FilledButton,
        'Agendar teste em 1 minuto',
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Agendar teste em 1 minuto'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(button),
        matchesSemantics(
          label: 'Agendar teste em 1 minuto',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });
}
