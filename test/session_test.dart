import 'dart:async';

import 'package:cuidarbem/application/session_cubit.dart';
import 'package:cuidarbem/models/usuario_model.dart';
import 'package:cuidarbem/models/vinculo_model.dart';
import 'package:cuidarbem/services/firestore_service.dart';
import 'package:cuidarbem/views/session_screen.dart';
import 'package:cuidarbem/views/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class RepositoryFake implements SessionRepository {
  RepositoryFake(this.value);
  SessionState value;
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<SessionState> load() async => value;
  @override
  Future<void> login(String email, String password) async {}
  @override
  Future<void> register(String email, String password) async {}
  @override
  Future<void> reset(String email) async {}
  @override
  Future<void> verify() async {}
  @override
  Future<void> refresh() async {}
  @override
  Future<void> createProfile(String name, String role) async {}
  @override
  Future<void> logout() async {
    value = const SessionState(SessionStatus.signedOut);
  }
}

class LinksFake implements LinksRepository {
  @override
  Stream<List<VinculoModel>> links(UsuarioModel user) => Stream.value([]);
  @override
  Future<Invitation> invite(String requestId) async =>
      Invitation('ABC123', DateTime.now().add(const Duration(minutes: 10)));
  @override
  Future<void> redeem(String code) async {}
  @override
  Future<void> revoke(String link) async {}
}

void main() {
  testWidgets(
    'Fonte 4 com teclado permite percorrer a conta por botoes acessiveis',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      tester.platformDispatcher.textScaleFactorTestValue = 4;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      final cubit = SessionCubit(
        RepositoryFake(const SessionState(SessionStatus.signedOut)),
      );
      try {
        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              theme: cuidarBemTheme(),
              home: SessionScreen(links: LinksFake()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel(RegExp('Rolar para baixo')), findsWidgets);
        await tester.tap(find.byIcon(Icons.arrow_downward));
        await tester.pumpAndSettle();
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(scroll.position.pixels, greaterThan(0));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      } finally {
        semantics.dispose();
        await tester.runAsync(cubit.close);
      }
    },
  );
  test('operacao concorrente nao duplica e falha nao vira sucesso', () async {
    final cubit = SessionCubit(
      RepositoryFake(const SessionState(SessionStatus.signedOut)),
    );
    await Future<void>.delayed(Duration.zero);
    final pending = Completer<void>();
    var calls = 0;
    final first = cubit.run(() {
      calls++;
      return pending.future;
    });
    await cubit.run(() async {
      calls++;
    });
    expect(calls, 1);
    pending.completeError(const SafeFailure('Falha segura'));
    await first;
    expect(cubit.state.message, 'Falha segura');
    expect(cubit.state.busy, false);
    await cubit.close();
  });
  for (final status in [
    SessionStatus.signedOut,
    SessionStatus.verifyEmail,
    SessionStatus.chooseProfile,
    SessionStatus.idoso,
    SessionStatus.cuidador,
  ]) {
    for (final scale in [1.0, 4.0]) {
      testWidgets('Roteamento $status fonte $scale', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final profile =
            status == SessionStatus.idoso || status == SessionStatus.cuidador
            ? UsuarioModel(
                id: 'fixture',
                nome: 'Fixture',
                perfil: status == SessionStatus.idoso ? 'Idoso' : 'Cuidador',
              )
            : null;
        final cubit = SessionCubit(
          RepositoryFake(SessionState(status, profile: profile)),
        );
        // A carga inicial termina no primeiro pumpWidget, sem timers artificiais.
        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: MaterialApp(
              theme: cuidarBemTheme(),
              home: SessionScreen(links: LinksFake()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (status == SessionStatus.idoso) {
          expect(find.text('Meu acompanhamento'), findsOneWidget);
          expect(find.text('Pessoas que acompanho'), findsNothing);
        }
        if (status == SessionStatus.cuidador) {
          expect(find.text('Pessoas que acompanho'), findsOneWidget);
          expect(find.text('Meu acompanhamento'), findsNothing);
        }
        for (final element in find.byType(FilledButton).evaluate()) {
          expect(
            (element.renderObject as RenderBox).size.height,
            greaterThanOrEqualTo(56),
          );
        }
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(cubit.close);
      });
    }
  }
}
