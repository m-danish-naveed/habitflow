import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'utils/validators.dart';
import 'widgets/app_text_field.dart';
import 'widgets/primary_button.dart';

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
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Lets one button validate every field in the form at once.
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    // Controllers hold resources, so always free them with the widget.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // context.watch rebuilds this widget whenever the StreamProvider emits.
    final user = context.watch<User?>();
    final String status =
        user == null ? 'Logged out' : 'Logged in as ${user.email}';

    // TEMPORARY: remove in Step 6.
    // A preview page that exercises the validators and reusable widgets.
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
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
                  AppTextField(
                    controller: _emailController,
                    label: 'Email',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _passwordController,
                    label: 'Password',
                    prefixIcon: Icons.lock_outline,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Test validation',
                    onPressed: () {
                      _formKey.currentState!.validate();
                    },
                  ),
                  const SizedBox(height: 16),
                  const PrimaryButton(
                    label: 'Loading state',
                    onPressed: null,
                    isLoading: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
