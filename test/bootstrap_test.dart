import 'dart:async';

import 'package:cuidarbem/application/bootstrap_cubit.dart';
import 'package:cuidarbem/services/firebase_bootstrap.dart';
import 'package:cuidarbem/views/bootstrap_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Sem configuração não chama Firebase', () async {
    var calls = 0;
    final cubit = BootstrapCubit(
      configured: false,
      initialize: () async {
        calls++;
      },
    );
    await cubit.start();
    expect(calls, 0);
    expect(cubit.state, BootstrapStatus.missingConfiguration);
    expect(const FirebaseConfiguration().isComplete, isFalse);
    await cubit.close();
  });
  test(
    'Inicialização concorrente é única e estado fechado tolera callback',
    () async {
      final completion = Completer<void>();
      var calls = 0;
      final cubit = BootstrapCubit(
        configured: true,
        initialize: () {
          calls++;
          return completion.future;
        },
      );
      final pending = cubit.start();
      await cubit.start();
      expect(calls, 1);
      await cubit.close();
      completion.complete();
      await pending;
    },
  );
  test('Falha permite nova tentativa e sucesso não reinicializa', () async {
    var calls = 0;
    final cubit = BootstrapCubit(
      configured: true,
      initialize: () async {
        if (++calls == 1) throw StateError('falha de teste');
      },
    );
    await cubit.start();
    expect(cubit.state, BootstrapStatus.failed);
    await cubit.start();
    expect(cubit.state, BootstrapStatus.ready);
    await cubit.start();
    expect(calls, 2);
    await cubit.close();
  });
  for (final scale in [1.0, 4.0]) {
    for (final failure in [false, true]) {
      testWidgets('Tela inicial escala $scale falha $failure', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final cubit = BootstrapCubit(
          configured: failure,
          initialize: () async {
            throw StateError('private');
          },
        );
        if (failure) await cubit.start();
        await tester.pumpWidget(
          BlocProvider.value(value: cubit, child: const CuidarBemApp()),
        );
        expect(
          find.text(
            failure ? 'Não foi possível iniciar' : 'Não foi possível iniciar',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('private'), findsNothing);
        expect(tester.takeException(), isNull);
        if (failure) {
          await tester.ensureVisible(find.byType(FilledButton));
          expect(
            tester.getSize(find.byType(FilledButton)).height,
            greaterThanOrEqualTo(56),
          );
          await tester.tap(find.byType(FilledButton));
          await tester.pumpAndSettle();
          expect(cubit.state, BootstrapStatus.failed);
        }
        await cubit.close();
      });
    }
  }
}
