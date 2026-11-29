import 'package:flutter_bloc/flutter_bloc.dart';

enum BootstrapStatus { missingConfiguration, starting, ready, failed }

class BootstrapFailure implements Exception {
  const BootstrapFailure(this.code);
  final String code;
}

class BootstrapCubit extends Cubit<BootstrapStatus> {
  BootstrapCubit({required this.configured, required this.initialize})
    : super(
        configured
            ? BootstrapStatus.starting
            : BootstrapStatus.missingConfiguration,
      );
  final bool configured;
  final Future<void> Function() initialize;
  bool _busy = false;
  String? failureCode;
  Future<void> start() async {
    if (!configured || _busy || isClosed || state == BootstrapStatus.ready) {
      return;
    }
    _busy = true;
    failureCode = null;
    emit(BootstrapStatus.starting);
    try {
      await initialize();
      if (!isClosed) emit(BootstrapStatus.ready);
    } catch (error) {
      failureCode = error is BootstrapFailure
          ? error.code
          : error.runtimeType.toString();
      // Não expor configurações ou exceções com dados privados.
      if (!isClosed) emit(BootstrapStatus.failed);
    } finally {
      _busy = false;
    }
  }
}
