import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../application/session_cubit.dart';
import '../models/usuario_model.dart';

class AuthService implements SessionRepository {
  AuthService(this.auth, this.db, this.functions);
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  @override
  Stream<void> get changes => auth.authStateChanges().map((_) {});
  @override
  Future<SessionState> load() async {
    final user = auth.currentUser;
    if (user == null) return const SessionState(SessionStatus.signedOut);
    if (!user.emailVerified) {
      return const SessionState(SessionStatus.verifyEmail);
    }
    final profile = await db
        .doc('usuarios/${user.uid}')
        .get(const GetOptions(source: Source.server));
    if (!profile.exists) return const SessionState(SessionStatus.chooseProfile);
    final model = UsuarioModel.fromMap(user.uid, profile.data()!);
    return SessionState(
      model.perfil == 'Idoso' ? SessionStatus.idoso : SessionStatus.cuidador,
      profile: model,
    );
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw SafeFailure(switch (error.code) {
        'weak-password' =>
          'Escolha uma senha mais forte, com pelo menos 8 caracteres.',
        'invalid-email' => 'Confira o endereço de e-mail.',
        'too-many-requests' => 'Aguarde antes de tentar novamente.',
        'network-request-failed' =>
          'Sem conexão com o serviço. Tente novamente.',
        'operation-not-allowed' => 'O acesso por e-mail ainda precisa ser habilitado pelo responsável pelo aplicativo.',
        _ =>
          'Não foi possível acessar ou criar a conta com os dados informados.',
      });
    } on FirebaseFunctionsException catch (error) {
      throw SafeFailure(
        error.code == 'unavailable' || error.code == 'not-found'
            ? 'O serviço de perfis e vínculos está indisponível. Confira o ambiente configurado.'
            : 'A operação não foi autorizada. Confira sua conta e tente novamente.',
      );
    }
  }

  @override
  Future<void> login(String email, String password) => _safe(() async {
    await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  });
  @override
  Future<void> register(String email, String password) => _safe(() async {
    if (password.length < 8) {
      throw const SafeFailure('Use pelo menos 8 caracteres na senha.');
    }
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user!.sendEmailVerification();
  });
  @override
  Future<void> reset(String email) => _safe(() async {
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') rethrow;
    }
  });
  @override
  Future<void> verify() => _safe(() async {
    await auth.currentUser?.sendEmailVerification();
  });
  @override
  Future<void> refresh() => _safe(() async {
    await auth.currentUser?.reload();
    await auth.currentUser?.getIdToken(true);
  });
  @override
  Future<void> createProfile(String name, String role) => _safe(() async {
    await functions.httpsCallable('createProfile').call<Map<String, dynamic>>({
      'nome': name.trim(),
      'tipo_perfil': role,
    });
  });
  @override
  Future<void> logout() => auth.signOut();
}
