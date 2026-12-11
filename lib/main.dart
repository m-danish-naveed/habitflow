// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

/// App entry point.
Future<void> main() async {
  // Firebase talks to the platform (Android), so Flutter's bindings
  // must be ready before we initialize it.
  WidgetsFlutterBinding.ensureInitialized();

  // Connect this app to the Firebase project defined in firebase_options.dart.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const HabitFlowApp());
}

/// Root widget: wires up app-wide state and the Material theme.
class HabitFlowApp extends StatelessWidget {
  const HabitFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // AuthService comes first because the two providers below read it.
        Provider<AuthService>(create: (_) => AuthService()),

        // UI-facing auth state (loading flag, error message, results).
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(context.read<AuthService>()),
        ),

        // Exposes the current login state to the whole widget tree.
        // Firebase emits a new User on sign-in and null on sign-out.
        // initialData: null means "logged out" until Firebase answers.
        StreamProvider<User?>(
          create: (context) => context.read<AuthService>().authStateChanges,
          initialData: null,
        ),
      ],
      child: MaterialApp(
        title: 'HabitFlow',
        // Hide the red debug ribbon in development screenshots.
        debugShowCheckedModeBanner: false,
        // Light and dark themes from lib/theme, following the phone setting.
        // themeMode: system until a user toggle arrives in Phase 6.
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        // AuthGate shows Login or Home based on the auth state.
        home: const AuthGate(),
      ),
    );
  }
}
