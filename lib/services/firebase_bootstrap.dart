import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'firebase_environment.dart';
import '../application/bootstrap_cubit.dart';

import 'package:flutter/services.dart';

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
      useFirebaseEmulators ||
      [apiKey, appId, projectId, senderId].every((s) => s.trim().isNotEmpty);
}

/// Nuvem usa opções reais; testes locais usam uma instância demo fornecida pelo SDK.
class FirebaseBootstrap {
  FirebaseBootstrap(this.configuration);
  final FirebaseConfiguration configuration;

  Future<void> initialize() async {
    try {
      await _initialize();
    } on FirebaseException catch (error) {
      throw BootstrapFailure('firebase/${error.code}');
    } on PlatformException catch (error) {
      throw BootstrapFailure('platform/${error.code}');
    }
  }

  Future<void> _initialize() async {
    if (!configuration.isComplete) throw StateError('Firebase não configurado');
    if (useFirebaseEmulators &&
        !Firebase.apps.any((app) => app.name == '[DEFAULT]')) {
      // A interface Firestore nativa consulta a instância padrão ao criar delegates.
      // Inicializar também essa instância pelo modo demo oficial, sem opções reais.
      await Firebase.initializeApp(
        name: '[DEFAULT]',
        demoProjectId: 'demo-cuidarbem',
      );
    }
    if (useFirebaseEmulators &&
        Firebase.app().options.projectId != 'demo-cuidarbem') {
      throw const BootstrapFailure('environment/default-app-mismatch');
    }
    final name = useFirebaseEmulators ? 'demo-cuidarbem' : '[DEFAULT]';
    final app = Firebase.apps.any((app) => app.name == name)
        ? Firebase.app(name)
        : useFirebaseEmulators
        ? await Firebase.initializeApp(demoProjectId: 'demo-cuidarbem')
        : await Firebase.initializeApp(
            options: FirebaseOptions(
              apiKey: configuration.apiKey,
              appId: configuration.appId,
              projectId: configuration.projectId,
              messagingSenderId: configuration.senderId,
              iosBundleId: configuration.iosBundleId.isEmpty
                  ? null
                  : configuration.iosBundleId,
            ),
          );
    final auth = FirebaseAuth.instanceFor(app: app);
    final db = FirebaseFirestore.instanceFor(app: app);
    final functions = FirebaseFunctions.instanceFor(app: app);
    db.settings = const Settings(persistenceEnabled: false);
    if (useFirebaseEmulators) {
      await auth.useAuthEmulator(
        '127.0.0.1',
        9099,
        automaticHostMapping: false,
      );
      db.useFirestoreEmulator('127.0.0.1', 8080, automaticHostMapping: false);
      functions.useFunctionsEmulator(
        '127.0.0.1',
        5001,
        automaticHostMapping: false,
      );
    } else {
      await FirebaseAppCheck.instanceFor(app: app).activate();
    }
  }
}
