import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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
    apiKey: 'AIzaSyDjIARW0aDR_WU4g8pfP52wUeUiPtIGXes',
    appId: '1:726867575427:web:b63918ba1f9a19ac5011b6',
    messagingSenderId: '726867575427',
    projectId: 'systemtech-863e4',
    authDomain: 'systemtech-863e4.firebaseapp.com',
    storageBucket: 'systemtech-863e4.firebasestorage.app',
    databaseURL: 'https://systemtech-863e4-default-rtdb.asia-southeast1.firebasedatabase.app',
    measurementId: 'G-FPTE7GEK35',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDjIARW0aDR_WU4g8pfP52wUeUiPtIGXes',
    appId: '1:726867575427:android:b63918ba1f9a19ac5011b6',
    messagingSenderId: '726867575427',
    projectId: 'systemtech-863e4',
    storageBucket: 'systemtech-863e4.firebasestorage.app',
    databaseURL: 'https://systemtech-863e4-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDjIARW0aDR_WU4g8pfP52wUeUiPtIGXes',
    appId: '1:726867575427:ios:b63918ba1f9a19ac5011b6',
    messagingSenderId: '726867575427',
    projectId: 'systemtech-863e4',
    storageBucket: 'systemtech-863e4.firebasestorage.app',
    databaseURL: 'https://systemtech-863e4-default-rtdb.asia-southeast1.firebasedatabase.app',
    iosBundleId: 'com.example.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDjIARW0aDR_WU4g8pfP52wUeUiPtIGXes',
    appId: '1:726867575427:ios:b63918ba1f9a19ac5011b6',
    messagingSenderId: '726867575427',
    projectId: 'systemtech-863e4',
    storageBucket: 'systemtech-863e4.firebasestorage.app',
    databaseURL: 'https://systemtech-863e4-default-rtdb.asia-southeast1.firebasedatabase.app',
    iosBundleId: 'com.example.app',
  );
}
