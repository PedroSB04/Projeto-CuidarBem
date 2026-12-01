import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'idoso/qrcode_idoso_screen.dart';

import '../application/session_cubit.dart';
import '../models/usuario_model.dart';
import '../models/vinculo_model.dart';
import '../services/firestore_service.dart';
import '../services/clinical_service.dart';
import 'clinical_screen.dart';
import 'operations_screen.dart';
import 'cuidador/scanner_vinculo_screen.dart';
import 'accessible_scroll_view.dart';
import 'section_navigation.dart';
import 'ui_components.dart';
import '../models/care_summary.dart';
import '../services/care_overview_repository.dart';
import 'cuidador/care_overview_card.dart';
import 'cuidador/agenda_consultas.dart';
import '../application/emergency_cubit.dart';
import '../services/sos_platform.dart';
import 'idoso/sos_screen.dart';

class LinksScreen extends StatefulWidget {
  const LinksScreen({
    required this.user,
    required this.repository,
    required this.title,
    super.key,
  });
  final UsuarioModel user;
  final LinksRepository repository;
  final String title;
  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> with WidgetsBindingObserver {
  EmergencyCubit? sos;
  ClinicalSession? _emergencySession;
  void prepareSos() {
    if (widget.repository is! FirestoreService ||
        widget.user.perfil != 'Idoso') {
      return;
    }
    final session = context.read<ClinicalSession>();
    _emergencySession = session;
    final actor = widget.user.id;
    sos = EmergencyCubit(
      actor: actor,
      elder: actor,
      openStore: () => session.store(actor),
      repository: session.service.emergency,
      platform: NativeSosPlatform(),
    );
    unawaited(sos!.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    sos?.foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      unawaited(sos?.refresh());
    } else {
      unawaited(sos?.stopSignal());
    }
  }

  final code = TextEditingController();
  Invitation? invitation;
  String? message, requestId;
  bool busy = false;
  int section = 0;
  late Stream<List<VinculoModel>> stream;
  Timer? expiry;
  final Map<String, Stream<CareSummary>> overviewStreams = {};
  @override
  void didUpdateWidget(covariant LinksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      final closing = sos?.close();
      if (closing != null) _emergencySession?.draining(closing);
      sos = null;
      prepareSos();
      stream = widget.repository.links(widget.user);
      expiry?.cancel();
      invitation = null;
      code.clear();
      overviewStreams.clear();
      section = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    stream = widget.repository.links(widget.user);
    prepareSos();
  }

  @override
  void dispose() {
    code.dispose();
    expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    final closing = sos?.close();
    if (closing != null) _emergencySession?.draining(closing);
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(
          () => message = error is SafeFailure ? error.message : 'Não foi possível concluir. Verifique a conexão e tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> invite() async {
    requestId ??= operationId();
    final result = await widget.repository.invite(requestId!);
    if (!mounted) return;
    requestId = null;
    expiry?.cancel();
    setState(
      () =>
          invitation = result.expiresAt.isAfter(DateTime.now()) ? result : null,
    );
    expiry = Timer(
      result.expiresAt.difference(DateTime.now()).isNegative
          ? Duration.zero
          : result.expiresAt.difference(DateTime.now()),
      () {
        if (mounted) {
          setState(() {
            invitation = null;
            message = 'Convite expirado. Gere outro para continuar.';
          });
        }
      },
    );
  }

  Future<void> openClinical(String elder) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ClinicalScreen(
          session: context.read<ClinicalSession>(),
          actor: widget.user.id,
          elder: elder,
          canManage: widget.user.perfil == 'Cuidador',
        ),
      ),
    );
  }

  Future<void> openAgenda(String elder) async {
    final session = context.read<ClinicalSession>();
    final local = await session.store(widget.user.id);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => AgendaConsultas(
          repository: session.service.appointments,
          actor: widget.user.id,
          elder: elder,
          canManage: widget.user.perfil == 'Cuidador',
          onClosing: session.draining,
          store: local,
          alarms: widget.user.id == elder ? session.appointmentAlarms : null,
        ),
      ),
    );
  }

  Future<void> openSos(String elder) async {
    final session = context.read<ClinicalSession>();
    final actor = widget.user.id;
    final controller = actor == elder
        ? sos!
        : EmergencyCubit(
            actor: actor,
            elder: elder,
            openStore: () => session.store(actor),
            repository: session.service.emergency,
            platform: NativeSosPlatform(),
          );
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SosScreen(
          controller: controller,
          canManage: widget.user.perfil == 'Cuidador',
          ownsController: actor != elder,
          onClosing: session.draining,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget button(String title, Future<void> Function() action) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: FilledButton(
        onPressed: busy ? null : () => run(action),
        child: Text(title),
      ),
    );
    final large =
        MediaQuery.textScalerOf(context).scale(20) > 26 ||
        MediaQuery.sizeOf(context).width < 360;
    return Scaffold(
      bottomNavigationBar: large
          ? null
          : NavigationBar(
              selectedIndex: section,
              onDestinationSelected: (value) => setState(() => section = value),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  label: 'Início',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_add_outlined),
                  label: 'Adicionar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  label: 'Conta',
                ),
              ],
            ),
      appBar: MediaQuery.viewInsetsOf(context).bottom > 0 || large
          ? null
          : AppBar(
              title: const Text('CuidarBem'),
              toolbarHeight: (MediaQuery.textScalerOf(context).scale(22) * 2.5)
                  .clamp(56, double.infinity),
            ),
      body: SafeArea(
        child: AccessibleScrollView(
          title: large ? 'CuidarBem' : null,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (section == 0)
                Text(
                  'Olá, ${widget.user.nome}',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              if (section == 0) const Text('Seus cuidados em um só lugar.'),
              if (section == 0)
                Text(
                  widget.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              if (section == 0 && sos != null)
                SosCard(
                  controller: sos!,
                  onSettings: () => openSos(widget.user.id),
                ),
              if (section == 0 && widget.user.perfil == 'Idoso') ...[
                button(
                  'Meus tratamentos e doses',
                  () => openClinical(widget.user.id),
                ),
                button(
                  'Minha agenda de consultas e exames',
                  () => openAgenda(widget.user.id),
                ),
              ],
              if (large)
                SectionNavigation(
                  labels: [
                    'Início',
                    'Adicionar pessoa',
                    'Minha conta e sincronização',
                  ],
                  selected: section,
                  onSelected: (value) => setState(() => section = value),
                ),
              if (section == 1) ...[
                Text(
                  'Adicionar pessoa',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text(
                  'O idoso gera um convite. O cuidador digita o código ou lê o QR Code para se conectar.',
                ),
                if (widget.user.perfil == 'Idoso') ...[
                  button('Gerar convite para cuidador', invite),
                  if (invitation != null)
                    QrCodeIdosoScreen(code: invitation!.code),
                ] else ...[
                  TextField(
                    controller: code,
                    maxLength: 6,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'Código'),
                  ),
                  button('Vincular por código', () async {
                    if (!RegExp(r'^[A-Za-z0-9]{6}$')
                        .hasMatch(code.text.trim())) {
                      throw const SafeFailure(
                        'Digite as seis letras ou números do convite.',
                      );
                    }
                    await widget.repository.redeem(code.text);
                    code.clear();
                    if (mounted) {
                      setState(
                        () => message = 'Vínculo confirmado pelo servidor.',
                      );
                    }
                  }),
                  button('Ler QR Code', () async {
                    final result = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                        builder: (_) => const ScannerVinculoScreen(),
                      ),
                    );
                    if (result != null && mounted) {
                      setState(() => code.text = result);
                    }
                  }),
                ],
              ],
              if (section == 0) ...[
                const Text('Seus vínculos'),
                StreamBuilder<List<VinculoModel>>(
                  key: ValueKey(widget.user.id),
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Column(
                        children: [
                          const Text(
                            'Não foi possível atualizar os vínculos. Verifique sua conexão.',
                          ),
                          button('Atualizar vínculos', () async {
                            setState(
                              () =>
                                  stream = widget.repository.links(widget.user),
                            );
                          }),
                        ],
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Text('Aguardando vínculos…');
                    }
                    final links = snapshot.data!;
                    if (links.isEmpty) {
                      return const Text('Nenhum vínculo cadastrado.');
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: links
                          .map(
                            (link) => ContentCard(
                              children: [
                                Text(
                                  '${widget.user.perfil == 'Idoso' ? link.nomeCuidador : link.nomeIdoso}: ${link.ativo ? 'Ativo' : 'Revogado'}',
                                ),
                                if (link.ativo &&
                                    widget.user.perfil == 'Cuidador')
                                  if (widget.repository is FirestoreService)
                                    CareOverviewCard(
                                      key: ValueKey(
                                        '${widget.user.id}:${link.idoso}',
                                      ),
                                      stream: overviewStreams.putIfAbsent(
                                        link.idoso,
                                        () => CareOverviewRepository(
                                          (widget.repository
                                                  as FirestoreService)
                                              .db,
                                        ).watch(link.idoso),
                                      ),
                                    ),
                                if (link.ativo &&
                                    widget.user.perfil == 'Cuidador')
                                  button(
                                    'Tratamentos de ${link.nomeIdoso}',
                                    () => openClinical(link.idoso),
                                  ),
                                if (link.ativo &&
                                    widget.user.perfil == 'Cuidador')
                                  button(
                                    'Agenda de ${link.nomeIdoso}',
                                    () => openAgenda(link.idoso),
                                  ),
                                if (link.ativo &&
                                    widget.user.perfil == 'Cuidador')
                                  button(
                                    'Contato SOS de ${link.nomeIdoso}',
                                    () => openSos(link.idoso),
                                  ),
                                if (link.ativo)
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => run(() async {
                                            final confirmed =
                                                await showDialog<bool>(
                                                  context: context,
                                                  builder: (context) =>
                                                      AlertDialog(
                                                        title: const Text(
                                                          'Revogar vínculo?',
                                                        ),
                                                        content: const Text(
                                                          'O vínculo será encerrado para as duas pessoas.',
                                                        ),
                                                        actions: [
                                                          TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                  context,
                                                                  false,
                                                                ),
                                                            child: const Text(
                                                              'Manter vínculo',
                                                            ),
                                                          ),
                                                          TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                  context,
                                                                  true,
                                                                ),
                                                            child: const Text(
                                                              'Revogar',
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                );
                                            if (confirmed == true) {
                                              await widget.repository.revoke(
                                                link.id,
                                              );
                                            }
                                          }),
                                    child: const Text('Remover vínculo'),
                                  ),
                              ],
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
              if (busy) const Text('Aguarde…'),
              if (message != null) StatusNotice(message!),
              if (section == 2) ...[
                Text(
                  'Minha conta',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                ContentCard(
                  children: [
                    Text(widget.user.nome),
                    Text('Perfil: ${widget.user.perfil}'),
                  ],
                ),
                const Text(
                  'Confira ações aguardando envio ou revise sua conta.',
                ),
                button('Sincronização e registros', () async {
                  final session = context.read<ClinicalSession>();
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => OperationsScreen(
                        session: session,
                        actor: widget.user.id,
                      ),
                    ),
                  );
                }),
                if (widget.user.perfil == 'Cuidador' &&
                    widget.repository is FirestoreService)
                  if (context.read<ClinicalSession>().push != null)
                    PushSettingsCard(
                      service: context.read<ClinicalSession>().push!,
                    ),
                button('Sair da conta', () async {
                  invitation = null;
                  code.clear();
                  final session = context.read<SessionCubit>();
                  await session.repository.logout();
                  await session.load();
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
