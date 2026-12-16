// Firebase settings for our project (pathfolio).
// Values come from Firebase console -> Project settings -> Your apps.
// These keys are not secret: Firestore security rules protect the data.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
            'Firebase is set up only for Android and Web (Chrome).');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCUt4q3_ehEp97ODJmkbQcU1D37p7UPL6w',
    appId: '1:446874725777:web:5824281fa2361618d2be30',
    messagingSenderId: '446874725777',
    projectId: 'pathfolio-9ddfa',
    authDomain: 'pathfolio-9ddfa.firebaseapp.com',
    storageBucket: 'pathfolio-9ddfa.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAv-dlGYD8OyofBcsVMvCPHpvPGpPzoQFM',
    appId: '1:446874725777:android:127eb4d52623bcb0d2be30',
    messagingSenderId: '446874725777',
    projectId: 'pathfolio-9ddfa',
    storageBucket: 'pathfolio-9ddfa.firebasestorage.app',
  );
}
