import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as sql;

import '../models/clinical_models.dart';
import 'firestore_service.dart';

abstract class ClinicalStore {
  Future<Map<String, dynamic>?> read(String key);
  Future<void> write(String key, Map<String, dynamic> value);
  Future<void> remove(String key);
  Future<List<DoseOperation>> operations();
  Future<void> enqueue(DoseOperation operation);
  Future<void> mark(String id, OperationStatus status);
  Future<void> close();
}

/// Nunca abre uma base sem senha nem substitui uma chave perdida automaticamente.
class EncryptedClinicalStore implements ClinicalStore {
  EncryptedClinicalStore._(this.database, this.actor);
  final sql.Database database;
  final String actor;
  static const secure = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  static Future<EncryptedClinicalStore> open(String uid) async {
    final name = base64Url.encode(utf8.encode(uid)).replaceAll('=', '');
    final path = '${await sql.getDatabasesPath()}/cuidarbem_$name.db';
    final keyName = 'clinical_key_$name';
    var key = await secure.read(key: keyName);
    if (key == null) {
      if (await File(path).exists()) {
        throw StateError('Chave local indisponível. A base foi preservada.');
      }
      key = operationId() + operationId();
      await secure.write(key: keyName, value: key);
      if (await secure.read(key: keyName) != key) {
        throw StateError('Chave não persistida.');
      }
    }
    final db = await sql.openDatabase(
      path,
      password: key,
      version: 2,
      onUpgrade: (db, old, next) async {
        if (old < 2) {
          await db.execute(
            "ALTER TABLE operations ADD COLUMN kind TEXT NOT NULL DEFAULT 'confirm'",
          );
          await db.execute('DROP INDEX pending_dose');
          await db.execute(
            "CREATE UNIQUE INDEX pending_dose ON operations(elder,dose) WHERE status IN ('pending','rejected') AND kind != 'snooze'",
          );
        }
      },
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE cache (id TEXT PRIMARY KEY, body TEXT NOT NULL)',
        );
        await db.execute(
          "CREATE TABLE operations (id TEXT PRIMARY KEY, actor TEXT NOT NULL, elder TEXT NOT NULL, dose TEXT NOT NULL, body TEXT NOT NULL, status TEXT NOT NULL, kind TEXT NOT NULL DEFAULT 'confirm')",
        );
        await db.execute(
          "CREATE UNIQUE INDEX pending_dose ON operations(elder,dose) WHERE status IN ('pending','rejected') AND kind != 'snooze'",
        );
      },
    );
    return EncryptedClinicalStore._(db, uid);
  }

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    final rows = await database.query(
      'cache',
      where: 'id = ?',
      whereArgs: [key],
    );
    return rows.isEmpty
        ? null
        : jsonDecode(rows.single['body'] as String) as Map<String, dynamic>;
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    await database.insert('cache', {
      'id': key,
      'body': jsonEncode(value),
    }, conflictAlgorithm: sql.ConflictAlgorithm.replace);
  }

  @override
  Future<void> remove(String key) async {
    await database.delete('cache', where: 'id = ?', whereArgs: [key]);
  }

  @override
  Future<List<DoseOperation>> operations() async => (await database.query(
    'operations',
    orderBy: 'rowid',
  )).map(DoseOperation.fromRow).toList();
  @override
  Future<void> enqueue(DoseOperation operation) async {
    if (operation.actor != actor) throw StateError('Conta divergente.');
    await database.transaction((tx) async {
      if (operation.data['action'] == 'adiado') {
        final rows = await tx.query(
          'operations',
          where: 'elder = ? AND dose = ? AND kind = ? AND status IN (?,?)',
          whereArgs: [
            operation.elder,
            operation.dose,
            'snooze',
            'pending',
            'processed',
          ],
        );
        if (rows
            .map(DoseOperation.fromRow)
            .any(
              (o) => o.data['snoozeNumber'] == operation.data['snoozeNumber'],
            )) {
          throw StateError('Adiamento já registrado.');
        }
      }
      await tx.insert('operations', operation.toRow());
    });
  }

  @override
  Future<void> mark(String id, OperationStatus status) async {
    await database.update(
      'operations',
      {'status': status.name},
      where: 'id = ? AND actor = ?',
      whereArgs: [id, actor],
    );
  }

  @override
  Future<void> close() => database.close();
}
