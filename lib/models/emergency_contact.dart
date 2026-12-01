String normalizeEmergencyPhone(String value) {
  if (!RegExp(r'^\+?[0-9 ()-]{8,40}$').hasMatch(value)) {
    throw const FormatException(
      'Informe telefone com DDD; use apenas números, espaços, parênteses, hífen e + inicial.',
    );
  }
  final number = value.replaceAll(RegExp(r'[ ()-]'), '');
  if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(number)) {
    throw const FormatException('Informe de 8 a 15 números, incluindo o DDD.');
  }
  return number;
}

class EmergencyContact {
  const EmergencyContact({
    required this.version,
    this.name,
    this.number,
    this.caregiver,
    this.updatedAt,
  });
  final int version;
  final String? name, number, caregiver;
  final DateTime? updatedAt;
  bool get active => number != null;
  factory EmergencyContact.fromMap(Map<String, dynamic> data) {
    final version = data['versao'];
    if (version is! int || version < 1) {
      throw const FormatException('Contato inválido.');
    }
    if (data['ativo'] != true) return EmergencyContact(version: version);
    final number = data['telefone'],
        name = data['nome'],
        care = data['cuidador_uid'];
    if (number is! String ||
        !RegExp(r'^\+?[0-9]{8,15}$').hasMatch(number) ||
        name is! String ||
        name.trim().isEmpty ||
        care is! String ||
        care.isEmpty) {
      throw const FormatException('Contato inválido.');
    }
    return EmergencyContact(
      version: version,
      name: name,
      number: number,
      caregiver: care,
      updatedAt: DateTime.tryParse(data['atualizado_em'] as String? ?? ''),
    );
  }
  Map<String, dynamic> toMap() => {
    'versao': version,
    'ativo': active,
    'nome': name,
    'telefone': number,
    'cuidador_uid': caregiver,
    'atualizado_em': updatedAt?.toUtc().toIso8601String(),
  };
}
