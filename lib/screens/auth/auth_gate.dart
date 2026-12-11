import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../home/home_screen.dart';
import 'login_screen.dart';

/// Picks the screen that matches the current auth state.
/// It listens to the Firebase auth stream, so a saved session is still there
/// after the app is closed and reopened: the user goes straight to Home.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = context.watch<User?>();

    // ValueKeys let AnimatedSwitcher treat the two screens as different
    // children and fade between them instead of swapping instantly.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: user == null
          ? const LoginScreen(key: ValueKey('login'))
          : const HomeScreen(key: ValueKey('home')),
    );
  }
}
