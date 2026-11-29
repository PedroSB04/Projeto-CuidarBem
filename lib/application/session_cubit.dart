import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/usuario_model.dart';

enum SessionStatus {
  loading,
  signedOut,
  verifyEmail,
  chooseProfile,
  idoso,
  cuidador,
  failed,
}

class SessionState {
  const SessionState(
    this.status, {
    this.profile,
    this.busy = false,
    this.message,
  });
  final SessionStatus status;
  final UsuarioModel? profile;
  final bool busy;
  final String? message;
}

class SafeFailure implements Exception {
  const SafeFailure(this.message);
  final String message;
}

abstract class SessionRepository {
  Stream<void> get changes;
  Future<SessionState> load();
  Future<void> login(String email, String password);
  Future<void> register(String email, String password);
  Future<void> reset(String email);
  Future<void> verify();
  Future<void> refresh();
  Future<void> createProfile(String name, String role);
  Future<void> logout();
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this.repository)
    : super(const SessionState(SessionStatus.loading)) {
    _subscription = repository.changes.listen(
      (_) => load(),
      onError: (_) {
        if (!isClosed) emit(const SessionState(SessionStatus.failed));
      },
    );
    load();
  }
  final SessionRepository repository;
  StreamSubscription<void>? _subscription;
  int _generation = 0;
  bool _busy = false;
  Future<void> load() async {
    final generation = ++_generation;
    try {
      final next = await repository.load();
      if (!isClosed && generation == _generation) emit(next);
    } catch (_) {
      if (!isClosed && generation == _generation) {
        emit(
          const SessionState(
            SessionStatus.failed,
            message: 'Não foi possível carregar seu perfil. Verifique a conexão e a disponibilidade do serviço.',
          ),
        );
      }
    }
  }

  Future<void> run(Future<void> Function() action, {String? success}) async {
    if (_busy || isClosed) return;
    _busy = true;
    emit(SessionState(state.status, profile: state.profile, busy: true));
    try {
      await action();
      await load();
      if (!isClosed) {
        emit(
          SessionState(state.status, profile: state.profile, message: success),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          SessionState(
            state.status,
            profile: state.profile,
            message: error is SafeFailure ? error.message : 'Não foi possível concluir. Verifique sua conexão e tente novamente.',
          ),
        );
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> close() async {
    ++_generation;
    await _subscription?.cancel();
    return super.close();
  }
}
