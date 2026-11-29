import 'package:material_ui/material_ui.dart';

import '../../models/usuario_model.dart';
import '../../services/firestore_service.dart';
import '../links_screen.dart';

class DashboardCuidador extends StatelessWidget {
  const DashboardCuidador({
    required this.user,
    required this.repository,
    super.key,
  });
  final UsuarioModel user;
  final LinksRepository repository;
  @override
  Widget build(BuildContext context) => LinksScreen(
    user: user,
    repository: repository,
    title: 'Pessoas que acompanho',
  );
}
