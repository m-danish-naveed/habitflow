import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'theme/app_colors.dart';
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
        // Light and dark themes from lib/theme, following the phone setting.
        // themeMode: system until a user toggle arrives in Phase 6.
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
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
    final String status =
        user == null ? 'Logged out' : 'Logged in as ${user.email}';

    // TEMPORARY: remove in Step 6.
    // A preview page so the new theme (colors, text, buttons, fields, chips)
    // can be checked on a real phone before real screens exist.
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                status,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () {},
                child: const Text('Primary button'),
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(hintText: 'Email'),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final category in const [
                    'Study',
                    'Health',
                    'Fitness',
                    'Personal',
                  ])
                    _CategoryChip(label: category),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small colored pill used only by the temporary theme preview.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.categoryColor(label),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
