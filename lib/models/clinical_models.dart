import 'dart:convert';

/// Quantidades em milésimos da unidade cadastrada, sem cálculo em ponto flutuante.
int parseQuantity(String input, {bool signed = false}) {
  final value = input.trim().replaceAll(',', '.');
  final match = RegExp(
    signed
        ? r'^(-?)(\d{1,7})(?:\.(\d{1,3}))?$'
        : r'^()(\d{1,7})(?:\.(\d{1,3}))?$',
  ).firstMatch(value);
  if (match == null) {
    throw const FormatException('Use até três casas decimais.');
  }
  final result =
      int.parse(match[2]!) * 1000 +
      int.parse((match[3] ?? '').padRight(3, '0'));
  if (result > 1000000000) {
    throw const FormatException('Quantidade muito grande.');
  }
  return match[1] == '-' ? -result : result;
}

String quantity(int value) {
  final fraction = (value.abs() % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '${value < 0 ? '-' : ''}${value.abs() ~/ 1000}${fraction.isEmpty ? '' : ',$fraction'}';
}

class ClinicalSnapshot {
  const ClinicalSnapshot({
    required this.medications,
    required this.doses,
    required this.receivedAt,
  });
  final List<Map<String, dynamic>> medications, doses;
  final DateTime receivedAt;
  Map<String, dynamic> toMap() => {
    'medications': medications,
    'doses': doses,
    'receivedAt': receivedAt.toUtc().toIso8601String(),
  };
  factory ClinicalSnapshot.fromMap(Map<String, dynamic> map) =>
      ClinicalSnapshot(
        medications: (map['medications'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        doses: (map['doses'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        receivedAt: DateTime.parse(map['receivedAt'] as String),
      );
}

enum OperationStatus { pending, processed, rejected, reviewed }

class DoseOperation {
  const DoseOperation({
    required this.actor,
    required this.id,
    required this.data,
    this.status = OperationStatus.pending,
  });
  final String actor, id;
  final Map<String, dynamic> data;
  final OperationStatus status;
  String get elder => data['elder'] as String;
  bool get isStock => data.containsKey('delta');
  String get dose =>
      isStock ? 'stock:${data['medId']}' : data['doseId'] as String;
  DoseOperation withStatus(OperationStatus value) =>
      DoseOperation(actor: actor, id: id, data: data, status: value);
  Map<String, Object?> toRow() => {
    'kind': data['action'] == 'adiado' ? 'snooze' : 'confirm',
    'id': id,
    'actor': actor,
    'elder': elder,
    'dose': dose,
    'body': jsonEncode(data),
    'status': status.name,
  };
  factory DoseOperation.fromRow(Map<String, Object?> row) => DoseOperation(
    actor: row['actor'] as String,
    id: row['id'] as String,
    data: jsonDecode(row['body'] as String) as Map<String, dynamic>,
    status: OperationStatus.values.byName(row['status'] as String),
  );
}
