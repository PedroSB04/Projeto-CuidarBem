import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'application/bootstrap_cubit.dart';
import 'services/firebase_bootstrap.dart';
import 'views/bootstrap_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const configuration = FirebaseConfiguration();
  final bootstrap = FirebaseBootstrap(configuration);
  runApp(
    BlocProvider(
      create: (_) => BootstrapCubit(
        configured: configuration.isComplete,
        initialize: bootstrap.initialize,
      )..start(),
      child: const CuidarBemApp(),
    ),
  );
}
