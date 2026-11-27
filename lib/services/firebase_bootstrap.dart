import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseConfiguration {
  const FirebaseConfiguration({
    this.apiKey = const String.fromEnvironment('FIREBASE_API_KEY'),
    this.appId = const String.fromEnvironment('FIREBASE_APP_ID'),
    this.projectId = const String.fromEnvironment('FIREBASE_PROJECT_ID'),
    this.senderId = const String.fromEnvironment('FIREBASE_SENDER_ID'),
    this.iosBundleId = const String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
  });
  final String apiKey, appId, projectId, senderId, iosBundleId;
  bool get isComplete =>
      [apiKey, appId, projectId, senderId].every((s) => s.trim().isNotEmpty);
}

/// Sem configuração real, nenhum SDK é inicializado. Sem operações de negócio nesta etapa.
class FirebaseBootstrap {
  FirebaseBootstrap(this.configuration);
  final FirebaseConfiguration configuration;

  Future<void> initialize() async {
    if (!configuration.isComplete) throw StateError('Firebase não configurado');
    final app = Firebase.apps.isEmpty
        ? await Firebase.initializeApp(
            options: FirebaseOptions(
              apiKey: configuration.apiKey,
              appId: configuration.appId,
              projectId: configuration.projectId,
              messagingSenderId: configuration.senderId,
              iosBundleId: configuration.iosBundleId.isEmpty
                  ? null
                  : configuration.iosBundleId,
            ),
          )
        : Firebase.app();
    FirebaseAuth.instanceFor(app: app);
    FirebaseFirestore.instanceFor(app: app);
    FirebaseFunctions.instanceFor(app: app);
  }
}
