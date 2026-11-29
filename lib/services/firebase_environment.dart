import 'package:firebase_core/firebase_core.dart';

const useFirebaseEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
FirebaseApp get applicationFirebaseApp =>
    Firebase.app(useFirebaseEmulators ? 'demo-cuidarbem' : '[DEFAULT]');
