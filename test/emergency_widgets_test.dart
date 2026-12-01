import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cuidarbem/application/emergency_cubit.dart';
import 'package:cuidarbem/views/accessible_scroll_view.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:cuidarbem/views/idoso/sos_screen.dart';
import 'package:cuidarbem/views/ui_components.dart';

import 'emergency_test.dart' show EmergencyRepoFake, SosPlatformFake;
import 'dose_sync_test.dart' show MemoryStore;

Widget app(Widget home, double scale) => MaterialApp(
  theme: cuidarBemTheme(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);
Future<void> closeController(WidgetTester t, EmergencyCubit c) async {
  await t.pumpWidget(const SizedBox());
  await t.runAsync(c.close);
}

void main() {
  for (final scale in [1.0, 4.0]) {
    testWidgets(
      'SOS fonte $scale: alvo grande, semântica contextual, contraste e um toque',
      (t) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final phone = SosPlatformFake(),
            repo = EmergencyRepoFake(),
            local = MemoryStore();
        final c = EmergencyCubit(
          actor: 'elder',
          elder: 'elder',
          openStore: () async => local,
          repository: repo,
          platform: phone,
        );
        await c.start();
        await t.pumpWidget(
          app(
            Scaffold(
              body: SafeArea(
                child: AccessibleScrollView(
                  child: SosCard(controller: c, onSettings: () {}),
                ),
              ),
            ),
            scale,
          ),
        );
        await t.pumpAndSettle();
        final semantics = t.ensureSemantics();
        try {
          await t.pumpAndSettle();
          final button = find.ancestor(
            of: find.text('SOS — ligar para o contato'),
            matching: find.byType(FilledButton),
          );
          await t.ensureVisible(button);
          await t.pumpAndSettle();
          final size = t.getSize(button);
          expect(size.height, greaterThanOrEqualTo(56));
          expect(size.width, greaterThanOrEqualTo(56));
          expect(
            find.bySemanticsLabel(
              'SOS: solicitar ligação para Contato fictício',
            ),
            findsOneWidget,
          );
          if (scale == 1) {
            await expectLater(t, meetsGuideline(androidTapTargetGuideline));
            await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
            // O matcher raster ficou bloqueado no engine headless desta maquina.
            // Conferir a propriedade WCAG numericamente nas cores reais do botao.
            final style = t.widget<FilledButton>(button).style!;
            final background = style.backgroundColor!.resolve({})!;
            final foreground = style.foregroundColor!.resolve({})!;
            final luminances = [
              background.computeLuminance(),
              foreground.computeLuminance(),
            ]..sort();
            expect(
              (luminances.last + .05) / (luminances.first + .05),
              greaterThanOrEqualTo(4.5),
            );
          }
          final rect = t.getRect(button);
          final scroll = t.getRect(find.byType(SingleChildScrollView));
          await t.tapAt(
            Offset(
              rect.center.dx,
              (rect.top + 24).clamp(scroll.top + 12, scroll.bottom - 12),
            ),
          );
          await t.pumpAndSettle();
          expect(phone.calls, hasLength(1));
          expect(t.takeException(), isNull);
        } finally {
          semantics.dispose();
          await closeController(t, c);
        }
      },
    );
  }
  testWidgets('SOS sem contato desabilita telefonia e não simula sucesso', (
    t,
  ) async {
    final phone = SosPlatformFake(), repo = EmergencyRepoFake()..contact = null;
    final c = EmergencyCubit(
      actor: 'elder',
      elder: 'elder',
      openStore: () async => MemoryStore(),
      repository: repo,
      platform: phone,
    );
    await c.start();
    await t.pumpWidget(
      app(
        Scaffold(
          body: AccessibleScrollView(
            child: SosCard(controller: c, onSettings: () {}),
          ),
        ),
        1,
      ),
    );
    await t.pumpAndSettle();
    expect(
      t
          .widget<FilledButton>(
            find.ancestor(
              of: find.text('SOS — ligar para o contato'),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    expect(phone.calls, isEmpty);
    await closeController(t, c);
  });
  testWidgets(
    'cabeçalho ampliado fica no conteúdo rolável com voltar visível, sem truncar título',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        app(
          const TaskPage(
            title: 'Contato e opções do SOS',
            children: [Text('Conteúdo de teste')],
          ),
          4,
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Voltar'), findsOneWidget);
      expect(find.text('Contato e opções do SOS'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'contato fonte máxima e campo inválido preservados sem gravação nem ligação',
    (t) async {
      final phone = SosPlatformFake(),
          repo = EmergencyRepoFake()..currentActor = 'care';
      final c = EmergencyCubit(
        actor: 'care',
        elder: 'elder',
        openStore: () async => MemoryStore(),
        repository: repo,
        platform: phone,
      );
      await c.start();
      await t.pumpWidget(app(SosScreen(controller: c, canManage: true), 4));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byType(TextField));
      await t.enterText(find.byType(TextField), '*123#');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      final save = find.text('Salvar meu telefone como contato SOS');
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      final button = find.ancestor(
        of: save,
        matching: find.byType(FilledButton),
      );
      final scroll = t.getRect(find.byType(SingleChildScrollView));
      final rect = t.getRect(button);
      await t.tapAt(
        Offset(
          rect.center.dx,
          (rect.top + 24).clamp(scroll.top + 12, scroll.bottom - 12),
        ),
      );
      await t.pumpAndSettle();
      expect(repo.writes, isEmpty);
      expect(phone.calls, isEmpty);
      expect(find.textContaining('Informe telefone com DDD'), findsOneWidget);
      expect(t.takeException(), isNull);
      await closeController(t, c);
    },
  );
}
