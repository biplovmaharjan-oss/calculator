import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/history_service.dart';
import '../theme.dart';
import 'calculator_screen.dart';
import 'login_screen.dart';

/// Decides what the user sees based on auth state.
///
/// FirebaseAuth persists the session on device, so after the one-time sign-in
/// this drops straight into the calculator on every later launch.
class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.authService,
    required this.historyService,
  });

  final AuthService authService;
  final HistoryService historyService;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            ),
          );
        }

        if (snapshot.data == null) {
          return LoginScreen(authService: authService);
        }

        return CalculatorScreen(
          // Keyed by uid so switching accounts rebuilds with clean state.
          key: ValueKey(snapshot.data!.uid),
          authService: authService,
          historyService: historyService,
        );
      },
    );
  }
}
