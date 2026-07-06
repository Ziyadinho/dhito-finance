import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseBootstrap {
  static Future<bool> initialize() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        return true;
      }

      final options = _optionsForCurrentPlatform();
      if (options != null) {
        await Firebase.initializeApp(options: options);
      } else {
        await Firebase.initializeApp();
      }
      return true;
    } catch (error) {
      debugPrint('Firebase initialization skipped: $error');
      return false;
    }
  }

  static FirebaseOptions? _optionsForCurrentPlatform() {
    if (kIsWeb) {
      return null;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _buildOptions(
          apiKey: const String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
          appId: const String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
          messagingSenderId: const String.fromEnvironment('FIREBASE_ANDROID_MESSAGING_SENDER_ID'),
          projectId: const String.fromEnvironment('FIREBASE_ANDROID_PROJECT_ID'),
          storageBucket: const String.fromEnvironment('FIREBASE_ANDROID_STORAGE_BUCKET'),
        );
      case TargetPlatform.iOS:
        return _buildOptions(
          apiKey: const String.fromEnvironment('FIREBASE_IOS_API_KEY'),
          appId: const String.fromEnvironment('FIREBASE_IOS_APP_ID'),
          messagingSenderId: const String.fromEnvironment('FIREBASE_IOS_MESSAGING_SENDER_ID'),
          projectId: const String.fromEnvironment('FIREBASE_IOS_PROJECT_ID'),
          iosBundleId: const String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
          storageBucket: const String.fromEnvironment('FIREBASE_IOS_STORAGE_BUCKET'),
        );
      default:
        return null;
    }
  }

  static FirebaseOptions? _buildOptions({
    required String apiKey,
    required String appId,
    required String messagingSenderId,
    required String projectId,
    String storageBucket = '',
    String iosBundleId = '',
  }) {
    if (apiKey.isEmpty ||
        appId.isEmpty ||
        messagingSenderId.isEmpty ||
        projectId.isEmpty) {
      return null;
    }

    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      storageBucket: storageBucket.isEmpty ? null : storageBucket,
      iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
    );
  }
}
