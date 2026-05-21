import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// Firebase configuration options for each platform.
/// Generated from GoogleService-Info.plist (iOS) and Firebase Console data.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (Platform.isIOS || Platform.isMacOS) {
      return ios;
    } else if (Platform.isAndroid) {
      return android;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAHWWfNfdbDORx-2MFE_jx26F23baW5GyA',
    appId: '1:182223325860:ios:67c7c6742df3f91ae53431',
    messagingSenderId: '182223325860',
    projectId: 'janarym-75f39',
    storageBucket: 'janarym-75f39.firebasestorage.app',
    iosBundleId: 'com.example.Janarym-AI',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAHWWfNfdbDORx-2MFE_jx26F23baW5GyA',
    appId: '1:182223325860:android:67c7c6742df3f91ae53431',
    messagingSenderId: '182223325860',
    projectId: 'janarym-75f39',
    storageBucket: 'janarym-75f39.firebasestorage.app',
  );
}
