import 'package:flutter_bloc/flutter_bloc.dart';

enum BootstrapStatus { missingConfiguration, starting, ready, failed }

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
  Future<void> start() async {
    if (!configured || _busy || isClosed || state == BootstrapStatus.ready) {
      return;
    }
    _busy = true;
    emit(BootstrapStatus.starting);
    try {
      await initialize();
      if (!isClosed) emit(BootstrapStatus.ready);
    } catch (_) {
      // Não expor configurações ou exceções com dados privados.
      if (!isClosed) emit(BootstrapStatus.failed);
    } finally {
      _busy = false;
    }
  }
}
