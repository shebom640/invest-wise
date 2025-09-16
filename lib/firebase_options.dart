import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are not supported for this platform.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyAZC3Rmqp0vcMC9m_DrP-yKbUtSfMnaU1Q",
  authDomain: "investwise-95821.firebaseapp.com",
  projectId: "investwise-95821",
  storageBucket: "investwise-95821.firebasestorage.app",
  messagingSenderId: "125859383744",
  appId: "1:125859383744:web:75a7c82414c3a67c73e025",
  measurementId: "G-NF1F5QFBMV"
  );
}
