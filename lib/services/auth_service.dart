import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../application/session_cubit.dart';
import '../models/usuario_model.dart';
import 'clinical_service.dart';

class AuthService implements SessionRepository {
  AuthService(this.auth, this.db, this.functions, {this.clinical});
  final ClinicalSession? clinical;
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
    DocumentSnapshot<Map<String, dynamic>> profile;
    try {
      profile = await db
          .doc('usuarios/${user.uid}')
          .get(const GetOptions(source: Source.server));
    } on FirebaseException catch (error) {
      if (!['unavailable', 'deadline-exceeded'].contains(error.code) ||
          clinical == null) {
        rethrow;
      }
      final cached = await (await clinical!.store(user.uid)).read('profile');
      if (cached == null) rethrow;
      final model = UsuarioModel.fromMap(user.uid, cached);
      return SessionState(
        model.perfil == 'Idoso' ? SessionStatus.idoso : SessionStatus.cuidador,
        profile: model,
        message: 'Perfil local. Aguardando o servidor.',
      );
    }
    if (!profile.exists) return const SessionState(SessionStatus.chooseProfile);
    final model = UsuarioModel.fromMap(user.uid, profile.data()!);
    unawaited(
      clinical?.push
          ?.synchronize(model.id, model.perfil)
          .catchError((Object _) {}),
    );
    if (clinical != null) {
      await (await clinical!.store(user.uid)).write('profile', {
        'id_usuario': model.id,
        'nome': model.nome,
        'tipo_perfil': model.perfil,
      });
    }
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
  Future<void> logout() async {
    final user = auth.currentUser;
    if (user?.emailVerified == true && clinical != null) {
      await clinical!.beforeLogout(user!.uid);
    }
    await auth.signOut();
  }
}
