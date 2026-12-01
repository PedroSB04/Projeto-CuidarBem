class ConsultaModel {
  const ConsultaModel(this.data);
  final Map<String, dynamic> data;
  String get id => data['id_consulta'] as String;
  int get version => data['versao'] as int;
  String get description => data['descricao'] as String;
  String get place => data['local'] as String;
  String get specialty => data['especialidade'] as String? ?? '';
  String get type => data['tipo'] as String;
  String get zone => data['fuso'] as String;
  String get wallTime => data['horario_local'] as String;
  DateTime get at => DateTime.parse(data['data_hora'] as String).toUtc();
  bool get canceled => data['cancelada'] == true;
  bool get fasting => data['requer_jejum'] == true;
  String get instructions => data['instrucoes_jejum'] as String? ?? '';
  DateTime? get fastingStart => data['inicio_jejum'] == null
      ? null
      : DateTime.parse(data['inicio_jejum'] as String).toUtc();
  List<DateTime> get fastingReminders => (data['avisos_jejum'] as List? ?? [])
      .map((s) => DateTime.parse(s as String).toUtc())
      .toList();
}
