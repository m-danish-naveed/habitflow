import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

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
    // MultiProvider lets us add more providers later without restructuring.
    return MultiProvider(
      providers: [
        // Exposes the current login state to the whole widget tree.
        // Firebase emits a new User on sign-in and null on sign-out.
        // initialData: null means "logged out" until Firebase answers.
        StreamProvider<User?>(
          create: (_) => FirebaseAuth.instance.authStateChanges(),
          initialData: null,
        ),
      ],
      child: MaterialApp(
        title: 'HabitFlow',
        // Hide the red debug ribbon in development screenshots.
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true, // Material 3 design system.
          colorSchemeSeed: Colors.teal, // Generates the app color palette.
        ),
        // Temporary home screen until real screens exist (later phase).
        home: const AuthGate(),
      ),
    );
  }
}

/// Decides what to show based on the Firebase auth state.
/// This is a placeholder: it proves Provider + Firebase Auth are connected.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // context.watch rebuilds this widget whenever the StreamProvider emits.
    final user = context.watch<User?>();

    return Scaffold(
      body: Center(
        child: user == null
            ? const Text('Logged out')
            : Text('Logged in as ${user.email}'),
      ),
    );
  }
}
