// Opciones de Firebase para Poleana.
//
// Escrito a mano desde android/app/google-services.json (proyecto
// poleana-79ac9, app Android com.daniel.poleana). No se usó
// `flutterfire configure` porque no hay login de Firebase CLI en
// esta VM. Si cambian los valores en la consola de Firebase, hay
// que actualizar este archivo (y google-services.json) a mano.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Opciones de Firebase para la app Poleana.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions no está configurado para Web. '
        'Agrega la app web en la consola de Firebase.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions no está configurado para iOS. '
          'Agrega la app iOS en la consola de Firebase.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions no está configurado para macOS.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions no está configurado para Windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions no está configurado para Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions no está configurado para esta plataforma.',
        );
    }
  }

  /// App Android com.daniel.poleana (proyecto poleana-79ac9).
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBFDMvCLDYJgD5RlFnUyaXkM0fq8OzJUHk',
    appId: '1:843246969303:android:20af4e9d41285f8540ab92',
    messagingSenderId: '843246969303',
    projectId: 'poleana-79ac9',
    storageBucket: 'poleana-79ac9.firebasestorage.app',
  );
}
