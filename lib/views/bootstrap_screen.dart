import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../application/bootstrap_cubit.dart';
import '../application/session_cubit.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/firebase_environment.dart';
import '../services/clinical_service.dart';
import '../services/notification_service.dart';
import '../services/alarm_coordinator.dart';
import 'idoso/alarme_modal.dart';
import 'session_screen.dart';
import 'app_theme.dart';
import 'cuidador/agenda_consultas.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

final appNavigator = GlobalKey<NavigatorState>();
bool alarmRouteOpen = false;

class CuidarBemApp extends StatelessWidget {
  const CuidarBemApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CuidarBem',
    navigatorKey: appNavigator,
    debugShowCheckedModeBanner: false,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: cuidarBemTheme(),
    home: BlocBuilder<BootstrapCubit, BootstrapStatus>(
      builder: (context, status) {
        if (status == BootstrapStatus.ready) {
          return RepositoryProvider<ClinicalSession>(
            dispose: (session) => session.dispose(),
            create: (_) => ClinicalSession(
              enablePush: true,
              ClinicalService(
                FirebaseAuth.instanceFor(app: applicationFirebaseApp),
                FirebaseFirestore.instanceFor(app: applicationFirebaseApp),
                FirebaseFunctions.instanceFor(app: applicationFirebaseApp),
              ),
              alarms: AlarmCoordinator(NotificationService()),
              onAgenda: (session, elder, appointment) async {
                final nav = appNavigator.currentState;
                if (nav == null || alarmRouteOpen) return;
                alarmRouteOpen = true;
                try {
                  final local = await session.store(elder);
                  await nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => AgendaConsultas(
                        repository: session.service.appointments,
                        actor: elder,
                        elder: elder,
                        canManage: false,
                        store: local,
                        alarms: session.appointmentAlarms,
                        focusId: appointment,
                        onClosing: session.draining,
                      ),
                    ),
                  );
                } finally {
                  alarmRouteOpen = false;
                }
              },
              onAlarm: (session, dose) async {
                final nav = appNavigator.currentState;
                if (nav == null || alarmRouteOpen) return;
                alarmRouteOpen = true;
                try {
                  await nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => AlarmeModal(session: session, dose: dose),
                    ),
                  );
                } finally {
                  alarmRouteOpen = false;
                }
              },
            ),
            child: BlocProvider(
              create: (context) => SessionCubit(
                AuthService(
                  FirebaseAuth.instanceFor(app: applicationFirebaseApp),
                  FirebaseFirestore.instanceFor(app: applicationFirebaseApp),
                  FirebaseFunctions.instanceFor(app: applicationFirebaseApp),
                  clinical: context.read<ClinicalSession>(),
                ),
              ),
              child: SessionScreen(
                links: FirestoreService(
                  FirebaseFirestore.instanceFor(app: applicationFirebaseApp),
                  FirebaseFunctions.instanceFor(app: applicationFirebaseApp),
                ),
              ),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('CuidarBem')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: BlocBuilder<BootstrapCubit, BootstrapStatus>(
                builder: (context, state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(switch (state) {
                      BootstrapStatus.missingConfiguration =>
                        'Configuração necessária',
                      BootstrapStatus.starting => 'Preparando o aplicativo',
                      BootstrapStatus.ready => 'Inicialização concluída',
                      BootstrapStatus.failed => 'Não foi possível iniciar',
                    }, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 24),
                    Text(switch (state) {
                      BootstrapStatus.missingConfiguration => 'O CuidarBem ainda precisa da configuração do serviço para funcionar. Nenhum dado de saúde foi carregado.',
                      BootstrapStatus.starting => 'Aguarde um momento.',
                      BootstrapStatus.ready => 'A base do CuidarBem está preparada. Cadastro e acompanhamento de saúde serão disponibilizados nas próximas etapas.',
                      BootstrapStatus.failed => 'Tente novamente. Se o problema continuar, solicite a revisão da configuração do aplicativo.',
                    }),
                    if (state == BootstrapStatus.failed) ...[
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () => context.read<BootstrapCubit>().start(),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
