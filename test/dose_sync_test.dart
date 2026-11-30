import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:cuidarbem/application/dose_sync.dart';
import 'package:cuidarbem/models/clinical_models.dart';
import 'package:cuidarbem/services/clinical_store.dart';

class MemoryStore implements ClinicalStore {
  final rows = <String, DoseOperation>{};
  final cache = <String, Map<String, dynamic>>{};
  @override
  Future<void> close() async {}
  @override
  Future<void> enqueue(DoseOperation op) async {
    rows[op.id] = op;
  }

  @override
  Future<void> mark(String id, OperationStatus status) async {
    rows[id] = rows[id]!.withStatus(status);
  }

  @override
  Future<List<DoseOperation>> operations() async => rows.values.toList();
  @override
  Future<Map<String, dynamic>?> read(String key) async => cache[key];
  @override
  Future<void> remove(String key) async {
    cache.remove(key);
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    cache[key] = value;
  }
}

class TestTransport implements DoseTransport {
  @override
  String? currentActor = 'origin';
  final sent = <Map<String, dynamic>>[];
  String? failure;
  Completer<void>? gate;
  int stockCalls = 0;
  @override
  Future<void> confirm(Map<String, dynamic> data) async {
    sent.add(Map.of(data));
    if (gate != null) await gate!.future;
    if (failure != null) throw ClinicalFailure(failure!);
  }

  @override
  Future<void> stockMovement(Map<String, dynamic> data) async {
    stockCalls++;
    await confirm(data);
  }
}

DoseOperation operation([String id = 'op']) => DoseOperation(
  actor: 'origin',
  id: id,
  data: {
    'elder': 'elder',
    'doseId': 'dose',
    'opId': id,
    'action': 'tomado',
    'declaredAt': '2026-11-29T12:00:00Z',
    'reason': '',
  },
);
void main() {
  test(
    'quantidades aceitam virgula sem arredondamento ou dosagem inferida',
    () {
      expect(parseQuantity('1,025'), 1025);
      expect(quantity(1025), '1,025');
      expect(parseQuantity('-0,5', signed: true), -500);
      for (final bad in ['1.0001', 'NaN', '1e3', '1 comprimido', '-1']) {
        expect(() => parseQuantity(bad), throwsFormatException);
      }
    },
  );
  test(
    'timeout preserva a operacao e repete exatamente o mesmo opId',
    () async {
      final store = MemoryStore();
      final transport = TestTransport()..failure = 'deadline-exceeded';
      await store.enqueue(operation());
      final sync = DoseSync('origin', store, transport);
      await sync.sync();
      expect(store.rows['op']!.status, OperationStatus.pending);
      transport.failure = null;
      await sync.sync();
      expect(transport.sent[0], transport.sent[1]);
      expect(store.rows['op']!.status, OperationStatus.processed);
    },
  );
  test(
    'revogacao rejeita explicitamente e limpa somente cache do idoso afetado',
    () async {
      final store = MemoryStore();
      final transport = TestTransport()..failure = 'permission-denied';
      await store.write('elder:elder', {'private': 'test'});
      await store.write('elder:other', {'private': 'other'});
      await store.enqueue(operation());
      await DoseSync('origin', store, transport).sync();
      expect(store.rows['op']!.status, OperationStatus.rejected);
      expect(await store.read('elder:elder'), isNull);
      expect(await store.read('elder:other'), isNotNull);
    },
  );
  test('troca de conta nao envia a fila da conta anterior', () async {
    final store = MemoryStore();
    final transport = TestTransport()..currentActor = 'other';
    await store.enqueue(operation());
    await DoseSync('origin', store, transport).sync();
    expect(transport.sent, isEmpty);
    expect(store.rows['op']!.status, OperationStatus.pending);
  });
  test('sincronizacoes concorrentes compartilham envio e estoque usa endpoint proprio', () async {
    final store = MemoryStore();
    final transport = TestTransport()..gate = Completer<void>();
    await store.enqueue(
      DoseOperation(
        actor: 'origin',
        id: 'stock',
        data: {
          'elder': 'elder',
          'medId': 'med',
          'opId': 'stock',
          'delta': 1000,
          'reason': 'Reposicao',
        },
      ),
    );
    final sync = DoseSync('origin', store, transport);
    final a = sync.sync();
    final b = sync.sync();
    await Future<void>.delayed(Duration.zero);
    transport.gate!.complete();
    await Future.wait([a, b]);
    expect(transport.stockCalls, 1);
    expect(store.rows['stock']!.status, OperationStatus.processed);
  });
}
