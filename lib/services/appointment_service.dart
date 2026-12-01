import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/consulta_model.dart';

import 'dart:async';

import '../application/dose_sync.dart';
import 'clinical_service.dart';

abstract class AppointmentRepository {
  String? get currentActor;
  Stream<void> get identityChanges;
  Stream<void> changes(String elder);
  Future<List<ConsultaModel>> fetch(String elder);
  Future<void> save(Map<String, dynamic> request);
  Future<void> cancel(Map<String, dynamic> request);
}

class AppointmentService implements AppointmentRepository {
  AppointmentService(this.clinical);
  final ClinicalService clinical;
  @override
  String? get currentActor => clinical.currentActor;
  @override
  Stream<void> get identityChanges =>
      clinical.auth.authStateChanges().map((_) {});
  @override
  Stream<void> changes(String elder) => clinical.db
      .collection('idosos/$elder/consultas_exames')
      .snapshots()
      .map((_) {});
  @override
  Future<List<ConsultaModel>> fetch(String elder) async {
    try {
      final rows = await clinical.db
          .collection('idosos/$elder/consultas_exames')
          .orderBy('data_hora')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 12));
      Object? json(Object? value) {
        if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
        if (value is List) return value.map(json).toList();
        if (value is Map<String, dynamic>) {
          return value.map((k, v) => MapEntry(k, json(v)));
        }
        return value;
      }

      return rows.docs
          .map((d) => ConsultaModel(json(d.data())! as Map<String, dynamic>))
          .toList();
    } on FirebaseException catch (e) {
      throw ClinicalFailure(e.code);
    } on TimeoutException {
      throw const ClinicalFailure('deadline-exceeded');
    }
  }

  @override
  Future<void> save(Map<String, dynamic> request) async {
    await clinical.call('saveAppointment', request);
  }

  @override
  Future<void> cancel(Map<String, dynamic> request) async {
    await clinical.call('cancelAppointment', request);
  }
}
