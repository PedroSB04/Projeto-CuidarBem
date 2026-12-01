import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../application/dose_sync.dart';
import '../models/emergency_contact.dart';
import 'clinical_service.dart';

abstract class EmergencyRepository {
  String? get currentActor;
  Stream<void> changes(String elder);
  Future<EmergencyContact?> fetch(String elder);
  Future<void> save(Map<String, dynamic> request);
  Future<void> clear(Map<String, dynamic> request);
}

class FirestoreEmergencyRepository implements EmergencyRepository {
  FirestoreEmergencyRepository(this.clinical);
  final ClinicalService clinical;
  @override
  String? get currentActor => clinical.currentActor;
  @override
  Stream<void> changes(String elder) => clinical.db
      .doc('idosos/$elder/configuracoes/emergencia')
      .snapshots()
      .map((_) {});
  @override
  Future<EmergencyContact?> fetch(String elder) async {
    try {
      final row = await clinical.db
          .doc('idosos/$elder/configuracoes/emergencia')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 12));
      final data = row.data();
      if (data == null) return null;
      final time = data['atualizado_em'];
      return EmergencyContact.fromMap({
        ...data,
        'atualizado_em': time is Timestamp
            ? time.toDate().toUtc().toIso8601String()
            : null,
      });
    } on FirebaseException catch (e) {
      throw ClinicalFailure(e.code);
    } on TimeoutException {
      throw const ClinicalFailure('deadline-exceeded');
    }
  }

  @override
  Future<void> save(Map<String, dynamic> request) async {
    await clinical.call('saveEmergencyContact', request);
  }

  @override
  Future<void> clear(Map<String, dynamic> request) async {
    await clinical.call('clearEmergencyContact', request);
  }
}
