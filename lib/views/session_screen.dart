import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../application/session_cubit.dart';
import '../services/firestore_service.dart';
import 'idoso/home_idoso_screen.dart';
import 'cuidador/dashboard_cuidador.dart';
import 'accessible_scroll_view.dart';
import 'ui_components.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({required this.links, super.key});
  final LinksRepository links;
  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    builder: (context, state) {
      if (state.status == SessionStatus.idoso) {
        return HomeIdosoScreen(user: state.profile!, repository: links);
      }
      if (state.status == SessionStatus.cuidador) {
        return DashboardCuidador(user: state.profile!, repository: links);
      }
      return const AccountScreen();
    },
  );
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  bool register = false, showPassword = false;
  String role = 'Idoso';
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    builder: (context, state) {
      final session = context.read<SessionCubit>();
      Widget button(
        String label,
        Future<void> Function() action, {
        String? success,
      }) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: FilledButton(
          onPressed: state.busy
              ? null
              : () => session.run(action, success: success),
          child: Text(label),
        ),
      );
      return Scaffold(
        appBar:
            MediaQuery.viewInsetsOf(context).bottom > 0 ||
                needsReadableHeading(context)
            ? null
            : AppBar(
                title: const Text('CuidarBem'),
                toolbarHeight:
                    (MediaQuery.textScalerOf(context).scale(22) * 2.5).clamp(
                      56,
                      double.infinity,
                    ),
              ),
        body: SafeArea(
          child: AccessibleScrollView(
            title: needsReadableHeading(context) ? 'CuidarBem' : null,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.status == SessionStatus.loading)
                  const Text('Carregando sua conta…'),
                if (state.status == SessionStatus.signedOut) ...[
                  Text(
                    register ? 'Criar conta' : 'Entrar',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  TextField(
                    controller: email,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                  ),
                  TextField(
                    controller: password,
                    obscureText: !showPassword,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      suffixIcon: IconButton(
                        tooltip: showPassword
                            ? 'Ocultar senha'
                            : 'Mostrar senha',
                        onPressed: () =>
                            setState(() => showPassword = !showPassword),
                        icon: Icon(
                          showPassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                      ),
                    ),
                  ),
                  if (register)
                    const Text('Use pelo menos oito caracteres na senha.'),
                  button(
                    register ? 'Cadastrar' : 'Entrar',
                    () => register
                        ? session.repository.register(email.text, password.text)
                        : session.repository.login(email.text, password.text),
                  ),
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () {
                            password.clear();
                            setState(() => register = !register);
                          },
                    child: Text(
                      register ? 'Já tenho uma conta' : 'Criar uma conta',
                    ),
                  ),
                  button(
                    'Recuperar senha',
                    () => session.repository.reset(email.text),
                    success: 'Se houver uma conta com esse e-mail, você receberá as instruções de recuperação.',
                  ),
                ],
                if (state.status == SessionStatus.verifyEmail) ...[
                  const Text(
                    'Verifique seu e-mail',
                    style: TextStyle(fontSize: 28),
                  ),
                  const Text(
                    'Abra o link enviado para seu e-mail. Depois volte e confirme abaixo.',
                  ),
                  button(
                    'Já verifiquei meu e-mail',
                    session.repository.refresh,
                  ),
                  button(
                    'Reenviar e-mail',
                    session.repository.verify,
                    success: 'Mensagem de verificação solicitada. Confira seu e-mail.',
                  ),
                  button('Sair', session.repository.logout),
                ],
                if (state.status == SessionStatus.chooseProfile) ...[
                  const Text('Complete seu cadastro'),
                  TextField(
                    controller: name,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      counterText: '',
                    ),
                  ),
                  const Text(
                    'Escolha como você usará o CuidarBem. O perfil será definido uma única vez.',
                  ),
                  for (final option in ['Idoso', 'Cuidador'])
                    Semantics(
                      selected: role == option,
                      child: FilledButton.tonal(
                        onPressed: state.busy
                            ? null
                            : () => setState(() => role = option),
                        child: Text(
                          '${role == option ? 'Selecionado: ' : ''}$option',
                        ),
                      ),
                    ),
                  const Text(
                    'Idoso: acompanha as próprias doses. Cuidador: organiza os tratamentos das pessoas vinculadas.',
                  ),
                  button(
                    'Confirmar perfil',
                    () => session.repository.createProfile(name.text, role),
                  ),
                  button('Sair', session.repository.logout),
                ],
                if (state.status == SessionStatus.failed) ...[
                  const Text('Não foi possível carregar sua conta.'),
                  button('Tentar novamente', session.repository.refresh),
                  button('Sair', session.repository.logout),
                ],
                if (state.busy)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Aguarde…'),
                  ),
                if (state.message != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(state.message!),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
