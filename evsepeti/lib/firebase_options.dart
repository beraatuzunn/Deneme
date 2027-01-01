import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Değerler `google-services.json` ve `GoogleService-Info.plist` dosyalarından.
/// Bu anahtarlar uygulama içinde durur; verileri güvenlik kuralları korur.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => switch (defaultTargetPlatform) {
    TargetPlatform.android => android,
    TargetPlatform.iOS => ios,
    _ => throw UnsupportedError('Firebase yalnız Android ve iOS için kurulu.'),
  };

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyBGy3UdG9heNkt5-8W89-7VSryEVVZAYY8',
    appId: '1:244779851719:android:3088c5798ee78c575183e2',
    messagingSenderId: '244779851719',
    projectId: 'evsepeti',
    storageBucket: 'evsepeti.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyARCCEoNksSmoTh9zXRIn87OXNfbYXETL8',
    appId: '1:244779851719:ios:6bcbba7cd5824f725183e2',
    messagingSenderId: '244779851719',
    projectId: 'evsepeti',
    storageBucket: 'evsepeti.firebasestorage.app',
    iosBundleId: 'com.evsepeti.evsepeti',
  );
}
