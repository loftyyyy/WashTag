// Firebase options for the WashTag customer app.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDwPabUHhvj4CDcKL99XCwoZxkPK1A6UdQ',
    appId: '1:581614444950:web:db7c3fc33f2e0345dbbdb7',
    messagingSenderId: '581614444950',
    projectId: 'washtag-b1212',
    authDomain: 'washtag-b1212.firebaseapp.com',
    storageBucket: 'washtag-b1212.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA4nbTVFVnkvbCL57JGbCve9R35W092Tkc',
    appId: '1:581614444950:android:0568eec8e0fbd48adbbdb7',
    messagingSenderId: '581614444950',
    projectId: 'washtag-b1212',
    storageBucket: 'washtag-b1212.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA0W_H_2ttbsVZ5RNBjPIfqrTxR5--KfQ0',
    appId: '1:581614444950:ios:7b59098b2d9847ecdbbdb7',
    messagingSenderId: '581614444950',
    projectId: 'washtag-b1212',
    storageBucket: 'washtag-b1212.firebasestorage.app',
    iosBundleId: 'com.example.washtag.customer',
  );
}
