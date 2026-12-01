import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/care_summary.dart';

class CareOverviewRepository {
  CareOverviewRepository(this.db);
  final FirebaseFirestore db;
  Stream<CareSummary> watch(String elder) => Stream<CareSummary>.multi((sink) {
    List<Map<String, dynamic>>? doses, medications;
    int? alerts;
    final invalid = <String>{};
    Map<String, dynamic> decode(Map<String, dynamic> value) => value.map(
      (key, value) =>
          MapEntry(key, value is Timestamp ? value.toDate().toUtc() : value),
    );
    void emit() {
      if (invalid.isEmpty &&
          doses != null &&
          medications != null &&
          alerts != null) {
        sink.add(
          CareSummary.calculate(
            doses!,
            medications!,
            alerts!,
            DateTime.now().toUtc(),
          ),
        );
      }
    }

    void error(String area) {
      invalid.add(area);
      sink.addError(StateError('Acompanhamento indisponível.'));
    }

    // A margem permite o período avançar sem perder documentos ainda na janela.
    final d = db
        .collection('idosos/$elder/registros_doses')
        .where(
          'horario_previsto',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime.now().toUtc().subtract(const Duration(days: 8)),
          ),
        )
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
          if (s.metadata.isFromCache) {
            if (doses != null) error('doses');
            return;
          }
          invalid.remove('doses');
          doses = s.docs.map((d) => decode(d.data())).toList();
          emit();
        }, onError: (Object _) => error('doses'));
    final m = db
        .collection('idosos/$elder/medicamentos')
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
          if (s.metadata.isFromCache) {
            if (medications != null) error('medications');
            return;
          }
          invalid.remove('medications');
          medications = s.docs.map((d) => d.data()).toList();
          emit();
        }, onError: (Object _) => error('medications'));
    final a = db
        .collection('idosos/$elder/alertas_doses')
        .where('ativo', isEqualTo: true)
        .snapshots(includeMetadataChanges: true)
        .listen((s) {
          if (s.metadata.isFromCache) {
            if (alerts != null) error('alerts');
            return;
          }
          invalid.remove('alerts');
          alerts = s.size;
          emit();
        }, onError: (Object _) => error('alerts'));
    final timer = Timer.periodic(const Duration(minutes: 1), (_) => emit());
    sink.onCancel = () async {
      timer.cancel();
      await d.cancel();
      await m.cancel();
      await a.cancel();
    };
  });
}
