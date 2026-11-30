import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../application/dose_sync.dart';
import '../application/session_cubit.dart';
import '../models/clinical_models.dart';
import 'clinical_store.dart';

class ClinicalService implements DoseTransport {
  ClinicalService(this.auth, this.db, this.functions);
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  @override
  String? get currentActor =>
      auth.currentUser?.emailVerified == true ? auth.currentUser?.uid : null;
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      return (await functions
              .httpsCallable(
                name,
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 12),
                ),
              )
              .call<Map<String, dynamic>>(data))
          .data;
    } on FirebaseFunctionsException catch (error) {
      throw ClinicalFailure(error.code);
    }
  }

  @override
  Future<void> confirm(Map<String, dynamic> data) async {
    await call('confirmDose', data);
  }

  @override
  Future<void> stockMovement(Map<String, dynamic> data) async {
    await call('stockMovement', data);
  }

  Stream<void> changes(String elder) => Stream<void>.multi((sink) {
    void changed(QuerySnapshot<Map<String, dynamic>> value) {
      if (!value.metadata.isFromCache) sink.add(null);
    }

    final a = db
        .collection('idosos/$elder/medicamentos')
        .snapshots()
        .listen(changed, onError: sink.addError);
    final b = db
        .collection('idosos/$elder/registros_doses')
        .where(
          'horario_previsto',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 30)),
          ),
        )
        .snapshots()
        .listen(changed, onError: sink.addError);
    sink.onCancel = () async {
      await a.cancel();
      await b.cancel();
    };
  });
  Future<ClinicalSnapshot> fetch(String elder) async {
    try {
      final results = await Future.wait([
        db
            .collection('idosos/$elder/medicamentos')
            .get(const GetOptions(source: Source.server)),
        db
            .collection('idosos/$elder/registros_doses')
            .where(
              'horario_previsto',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                DateTime.now().subtract(const Duration(days: 30)),
              ),
            )
            .orderBy('horario_previsto')
            .get(const GetOptions(source: Source.server)),
      ]).timeout(const Duration(seconds: 12));
      Map<String, dynamic> jsonMap(Map<String, dynamic> data) => data.map(
        (key, value) => MapEntry(
          key,
          value is Timestamp ? value.toDate().toUtc().toIso8601String() : value,
        ),
      );
      return ClinicalSnapshot(
        medications: results[0].docs
            .map((d) => {...jsonMap(d.data()), 'id': d.id})
            .toList(),
        doses: results[1].docs
            .map((d) => {...jsonMap(d.data()), 'id': d.id})
            .toList(),
        receivedAt: DateTime.now().toUtc(),
      );
    } on FirebaseException catch (error) {
      throw ClinicalFailure(error.code);
    } on TimeoutException {
      throw const ClinicalFailure('deadline-exceeded');
    }
  }
}

/// Uma base por conta; o UID autenticado é revalidado em cada uso e envio.
class ClinicalSession with WidgetsBindingObserver {
  ClinicalSession(this.service) {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => synchronize());
    _authChanges = service.auth.authStateChanges().listen((_) => synchronize());
  }
  final ClinicalService service;
  Timer? _timer;
  StreamSubscription<User?>? _authChanges;
  Future<void>? _sending;
  final Set<Future<void>> _closing = {};
  bool _loggingOut = false, _disposed = false;
  final Map<String, Future<EncryptedClinicalStore>> _stores = {};
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(synchronize());
  }

  void draining(Future<void> close) {
    _closing.add(close);
    unawaited(
      close.then(
        (_) {
          _closing.remove(close);
        },
        onError: (Object error, StackTrace stack) {
          _closing.remove(close);
        },
      ),
    );
  }

  Future<void> synchronize() =>
      _sending ??= _synchronize().whenComplete(() => _sending = null);
  Future<void> _synchronize() async {
    final actor = service.currentActor;
    if (actor == null || _loggingOut || _disposed) return;
    try {
      await DoseSync(actor, await store(actor), service).sync();
    } catch (_) {
      /* A fila permanece no armazenamento seguro. */
    }
  }

  Future<EncryptedClinicalStore> store(String actor) {
    if (service.currentActor != actor) {
      throw const SafeFailure('Entre novamente na conta de origem.');
    }
    return _stores.putIfAbsent(
      actor,
      () => EncryptedClinicalStore.open(actor).catchError((Object error) {
        _stores.remove(actor);
        throw error;
      }),
    );
  }

  Future<void> beforeLogout(String actor) async {
    _loggingOut = true;
    try {
      await _sending;
      await Future.wait(_closing.toList());
      final local = await store(actor);
      final operations = await local.operations();
      if (operations.any(
        (o) =>
            o.status == OperationStatus.pending ||
            o.status == OperationStatus.rejected,
      )) {
        throw const SafeFailure(
          'Há ações pendentes ou rejeitadas. Abra Tratamentos e doses para sincronizar ou revisar antes de sair.',
        );
      }
      await local.database.delete('cache');
      await local.close();
      _stores.remove(actor);
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    await _authChanges?.cancel();
    await _sending;
    await Future.wait(_closing.toList());
    for (final future in _stores.values) {
      try {
        await (await future).close();
      } catch (_) {
        /* Não remover dados nem chaves. */
      }
    }
    _stores.clear();
  }
}
