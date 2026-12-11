// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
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

  /// Runs one provider call and shows success or the provider's error.
  Future<void> _run(Future<bool> Function() action, String success) async {
    // Grab the messenger before awaiting so we never use a stale context.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final AuthProvider authProvider = context.read<AuthProvider>();

    final bool ok = await action();
    if (!mounted) {
      return;
    }

    final String message = ok
        ? success
        : authProvider.errorMessage ?? 'Something went wrong. Please try again.';
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    // context.watch rebuilds this widget whenever the StreamProvider emits.
    final user = context.watch<User?>();
    // Watching AuthProvider rebuilds the buttons while a request runs.
    final AuthProvider authProvider = context.watch<AuthProvider>();
    final String status =
        user == null ? 'Logged out' : 'Logged in as ${user.email}';

    // TEMPORARY: remove in Step 6.
    // A preview page that exercises the widgets and AuthProvider.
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
                  // These buttons go through AuthProvider, never the service.
                  PrimaryButton(
                    label: 'Test register',
                    onPressed: () => _run(
                      () => authProvider.register(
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
                    isLoading: authProvider.isLoading,
                    onPressed: () => _run(
                      () => authProvider.login(
                        email: _emailController.text,
                        password: _passwordController.text,
                      ),
                      'Logged in.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Test logout',
                    onPressed: () async {
                      final ScaffoldMessengerState messenger =
                          ScaffoldMessenger.of(context);
                      await authProvider.logout();
                      if (!mounted) {
                        return;
                      }
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            authProvider.errorMessage ?? 'Logged out.',
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'Test reset password',
                    onPressed: () => _run(
                      () => authProvider.sendPasswordReset(
                        _emailController.text,
                      ),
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
