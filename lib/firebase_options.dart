import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError('Maruti Srishti is configured for Android only.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBULBb5FfjacH-0m7afIUe6zAHiySmptc4',
    appId: '1:449564580163:android:1756b3615e1e8161e5b7f6',
    messagingSenderId: '449564580163',
    projectId: 'maruti-srishti',
    storageBucket: 'maruti-srishti.firebasestorage.app',
  );
}
