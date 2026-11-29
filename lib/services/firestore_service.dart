import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../application/session_cubit.dart';
import '../models/usuario_model.dart';
import '../models/vinculo_model.dart';

String operationId() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

class Invitation {
  const Invitation(this.code, this.expiresAt);
  final String code;
  final DateTime expiresAt;
}

abstract class LinksRepository {
  Stream<List<VinculoModel>> links(UsuarioModel user);
  Future<Invitation> invite(String requestId);
  Future<void> redeem(String code);
  Future<void> revoke(String link);
}

class FirestoreService implements LinksRepository {
  FirestoreService(this.db, this.functions);
  final FirebaseFirestore db;
  final FirebaseFunctions functions;
  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> data,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    var installation = preferences.getString('installation_id');
    if (installation == null) {
      installation = operationId();
      if (!await preferences.setString('installation_id', installation)) {
        throw const SafeFailure('Não foi possível preparar este aparelho.');
      }
    }
    try {
      final response = await functions
          .httpsCallable(name)
          .call<Map<String, dynamic>>({
            ...data,
            if (name != 'revokeLink') 'installation': installation,
          });
      return response.data;
    } on FirebaseFunctionsException catch (error) {
      throw SafeFailure(
        error.code == 'resource-exhausted'
            ? 'Muitas tentativas. Aguarde dez minutos.'
            : 'Operação não concluída. Confira o convite, a conexão e a disponibilidade do serviço.',
      );
    }
  }

  @override
  Stream<List<VinculoModel>> links(UsuarioModel user) => db
      .collection('vinculos')
      .where(
        user.perfil == 'Idoso' ? 'id_idoso' : 'id_cuidador',
        isEqualTo: user.id,
      )
      .snapshots(includeMetadataChanges: true)
      .map((snapshot) {
        if (snapshot.metadata.isFromCache) {
          throw const SafeFailure('Aguardando confirmação do servidor.');
        }
        return snapshot.docs.map((doc) {
          final data = doc.data();
          return VinculoModel(
            doc.id,
            data['id_idoso'] as String,
            data['id_cuidador'] as String,
            data['status'] == 'ativo',
            data['nome_idoso'] as String? ?? 'Pessoa idosa',
            data['nome_cuidador'] as String? ?? 'Cuidador',
          );
        }).toList();
      });
  @override
  Future<Invitation> invite(String requestId) async {
    final data = await _call('issueInvite', {'requestId': requestId});
    return Invitation(
      data['code'] as String,
      DateTime.fromMillisecondsSinceEpoch(data['expiresAt'] as int),
    );
  }

  @override
  Future<void> redeem(String code) async {
    await _call('redeemInvite', {'code': code});
  }

  @override
  Future<void> revoke(String link) async {
    await _call('revokeLink', {'link': link});
  }
}
