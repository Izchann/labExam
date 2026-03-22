import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return ios;
    }
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return windows;
    }
    if (defaultTargetPlatform == TargetPlatform.linux) {
      return linux;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      return macos;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are not supported for this platform.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDjIbWqlK03sRIUxIigtOqB3GurMY_sDtU',
    appId: '1:910744653877:android:561ef7e3a180d0d3c5217c',
    messagingSenderId: '910744653877',
    projectId: 'lab1-2-add7f',
    storageBucket: 'lab1-2-add7f.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDjIbWqlK03sRIUxIigtOqB3GurMY_sDtU',
    appId: '1:910744653877:ios:561ef7e3a180d0d3c5217c',
    messagingSenderId: '910744653877',
    projectId: 'lab1-2-add7f',
    storageBucket: 'lab1-2-add7f.firebasestorage.app',
    iosBundleId: 'com.example.flutterApplication1',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDjIbWqlK03sRIUxIigtOqB3GurMY_sDtU',
    appId: '1:910744653877:windows:561ef7e3a180d0d3c5217c',
    messagingSenderId: '910744653877',
    projectId: 'lab1-2-add7f',
    storageBucket: 'lab1-2-add7f.firebasestorage.app',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyDjIbWqlK03sRIUxIigtOqB3GurMY_sDtU',
    appId: '1:910744653877:linux:561ef7e3a180d0d3c5217c',
    messagingSenderId: '910744653877',
    projectId: 'lab1-2-add7f',
    storageBucket: 'lab1-2-add7f.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDjIbWqlK03sRIUxIigtOqB3GurMY_sDtU',
    appId: '1:910744653877:macos:561ef7e3a180d0d3c5217c',
    messagingSenderId: '910744653877',
    projectId: 'lab1-2-add7f',
    storageBucket: 'lab1-2-add7f.firebasestorage.app',
    iosBundleId: 'com.example.flutterApplication1',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDjIbWqlK03sRIUxIigtOqB3GurMY_sDtU',
    appId: '1:910744653877:web:561ef7e3a180d0d3c5217c',
    messagingSenderId: '910744653877',
    projectId: 'lab1-2-add7f',
    storageBucket: 'lab1-2-add7f.firebasestorage.app',
    authDomain: 'lab1-2-add7f.firebaseapp.com',
    measurementId: 'G-K2NPSPBT0E',
  );
}
