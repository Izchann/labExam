import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB2Nd8LjKF_G4PnF9jSzIVYfeTiTnQQTc8',
    appId: '1:863549347808:web:de16c839c0f4c17cdebd85',
    messagingSenderId: '863549347808',
    projectId: 'lab1and2-af943',
    authDomain: 'lab1and2-af943.firebaseapp.com',
    storageBucket: 'lab1and2-af943.firebasestorage.app',
    measurementId: 'G-Q7N7FLZ7WX',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB2Nd8LjKF_G4PnF9jSzIVYfeTiTnQQTc8',
    appId: '1:863549347808:android:YOUR_ANDROID_APP_ID',
    messagingSenderId: '863549347808',
    projectId: 'lab1and2-af943',
    storageBucket: 'lab1and2-af943.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB2Nd8LjKF_G4PnF9jSzIVYfeTiTnQQTc8',
    appId: '1:863549347808:ios:YOUR_IOS_APP_ID',
    messagingSenderId: '863549347808',
    projectId: 'lab1and2-af943',
    storageBucket: 'lab1and2-af943.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB2Nd8LjKF_G4PnF9jSzIVYfeTiTnQQTc8',
    appId: '1:863549347808:macos:YOUR_MACOS_APP_ID',
    messagingSenderId: '863549347808',
    projectId: 'lab1and2-af943',
    storageBucket: 'lab1and2-af943.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyB2Nd8LjKF_G4PnF9jSzIVYfeTiTnQQTc8',
    appId: '1:863549347808:windows:YOUR_WINDOWS_APP_ID',
    messagingSenderId: '863549347808',
    projectId: 'lab1and2-af943',
    storageBucket: 'lab1and2-af943.firebasestorage.app',
  );
}

enum TargetPlatform {
  android,
  iOS,
  macOS,
  windows,
  linux,
  web,
}

TargetPlatform defaultTargetPlatform = TargetPlatform.android;
