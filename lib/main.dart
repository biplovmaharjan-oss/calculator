import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/history_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? initError;
  try {
    // No `options:` on purpose. The google-services Gradle plugin reads
    // android/app/google-services.json at build time and bakes the project
    // keys into the APK's resources, which is where the native Firebase SDK
    // picks them up. (iOS does the same with GoogleService-Info.plist.)
    await Firebase.initializeApp();
  } catch (e) {
    // Surface the problem in-app instead of a blank screen. The usual cause is
    // a missing google-services.json or the Gradle plugin not being applied.
    initError = e;
  }

  runApp(CalculatorApp(initError: initError));
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key, this.initError});

  final Object? initError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: initError != null
          ? _FirebaseErrorScreen(error: initError!)
          : AuthGate(
              authService: AuthService(),
              historyService: HistoryService(),
            ),
    );
  }
}

class _FirebaseErrorScreen extends StatelessWidget {
  const _FirebaseErrorScreen({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppTheme.accent, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Firebase is not configured',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Check that android/app/google-services.json exists and that '
                'its package_name matches the applicationId in '
                'android/app/build.gradle.kts, then rebuild with '
                '`flutter clean && flutter run`. See SETUP.md.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.textMuted, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 20),
              Text(
                '$error',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}