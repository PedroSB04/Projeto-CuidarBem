class UsuarioModel {
  const UsuarioModel({
    required this.id,
    required this.nome,
    required this.perfil,
  });
  final String id, nome, perfil;
  factory UsuarioModel.fromMap(String id, Map<String, dynamic> data) {
    if (data['id_usuario'] != id ||
        !['Idoso', 'Cuidador'].contains(data['tipo_perfil']) ||
        data['nome'] is! String) {
      throw const FormatException('Perfil inválido');
    }
    return UsuarioModel(
      id: id,
      nome: data['nome'] as String,
      perfil: data['tipo_perfil'] as String,
    );
  }
}
