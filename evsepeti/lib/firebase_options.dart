import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Değerler `google-services.json`, `GoogleService-Info.plist` ve web
/// `firebaseConfig` kaynaklı.
/// Bu anahtarlar uygulama içinde durur; verileri güvenlik kuralları korur.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // Web'de defaultTargetPlatform tarayıcının sistemini verir; önce bakılır.
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError('Firebase bu platform için kurulu değil.'),
    };
  }

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyAMalS6338yieLjrvfjEd-QN_xb-Zx6g1g',
    appId: '1:244779851719:web:00fd38a22b042d035183e2',
    messagingSenderId: '244779851719',
    projectId: 'evsepeti',
    authDomain: 'evsepeti.firebaseapp.com',
    storageBucket: 'evsepeti.firebasestorage.app',
  );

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
