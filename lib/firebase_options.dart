// PLACEHOLDER — replace by running:
//
//     dart pub global activate flutterfire_cli
//     flutterfire configure
//
// That command generates this file with your real project keys and writes the
// platform config (android/app/google-services.json, ios/Runner/
// GoogleService-Info.plist). See SETUP.md for the full walkthrough.
//
// ignore_for_file: type=lint

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(_notConfigured('web'));
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        throw UnsupportedError(_notConfigured('android'));
      case TargetPlatform.iOS:
        throw UnsupportedError(_notConfigured('ios'));
      default:
        throw UnsupportedError(
          _notConfigured(defaultTargetPlatform.name),
        );
    }
  }

  static String _notConfigured(String platform) =>
      'Firebase has not been configured for $platform yet.\n'
      'Run `flutterfire configure` in the project root to generate '
      'lib/firebase_options.dart. See SETUP.md.';
}
