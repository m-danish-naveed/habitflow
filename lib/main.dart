import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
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

  // TEMPORARY: screens must not call services directly; Step 5 adds
  // AuthProvider and these buttons will go through it instead.
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    // Controllers hold resources, so always free them with the widget.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Runs one service call and reports success or the friendly failure.
  Future<void> _run(Future<void> Function() action, String success) async {
    // Grab the messenger before awaiting so we never use a stale context.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
    } on AuthFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // context.watch rebuilds this widget whenever the StreamProvider emits.
    final user = context.watch<User?>();
    final String status =
        user == null ? 'Logged out' : 'Logged in as ${user.email}';

    // TEMPORARY: remove in Step 6.
    // A preview page that exercises the widgets and the auth service.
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
                  // These buttons call AuthService directly only to prove the
                  // service works. Step 5 routes them through AuthProvider.
                  PrimaryButton(
                    label: 'Test register',
                    onPressed: () => _run(
                      () => _authService.register(
                        name: 'Test User',
                        email: _emailController.text,
                        password: _passwordController.text,
                      ),
                      'Account created.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Test login',
                    onPressed: () => _run(
                      () => _authService.login(
                        email: _emailController.text,
                        password: _passwordController.text,
                      ),
                      'Logged in.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Test logout',
                    onPressed: () => _run(
                      _authService.logout,
                      'Logged out.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Test reset password',
                    onPressed: () => _run(
                      () =>
                          _authService.sendPasswordReset(_emailController.text),
                      'Password reset email sent.',
                    ),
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
