// The Firebase SDK exports its own AuthProvider, so hide it here.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/app_lock_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/circle_provider.dart';
import 'providers/circle_stats_coordinator.dart';
import 'providers/completion_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/habit_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/reminder_coordinator.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/app_lock_service.dart';
import 'services/auth_service.dart';
import 'services/chat_read_service.dart';
import 'services/chat_service.dart';
import 'services/circle_service.dart';
import 'services/completion_service.dart';
import 'services/connectivity_service.dart';
import 'services/habit_service.dart';
import 'services/notification_service.dart';
import 'services/onboarding_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';
import 'utils/lock_timeout.dart';
import 'widgets/app_lock_gate.dart';

/// App entry point.
Future<void> main() async {
  // Firebase talks to the platform (Android), so Flutter's bindings
  // must be ready before we initialize it.
  WidgetsFlutterBinding.ensureInitialized();

  // Let the app draw behind the system bars; the theme colours them below.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Connect this app to the Firebase project defined in firebase_options.dart.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Read the intro flag once, before the first frame is drawn.
  final bool onboardingSeen = await OnboardingService().hasSeenOnboarding();

  // Prepare notifications before the first frame so the channel exists.
  final NotificationService notifications = NotificationService();
  await notifications.init();

  // Load the saved theme before runApp so the very first frame is already
  // drawn with the right theme (no light flash on a dark-mode phone).
  final SettingsService settings = SettingsService();
  final ThemeMode themeMode = await settings.loadThemeMode();

  // The current sign-in state is known before the first frame, so a lock
  // screen can appear immediately and the login screen no longer flashes for
  // a signed-in user.
  final User? firstUser = await FirebaseAuth.instance.authStateChanges().first
      .timeout(
        const Duration(seconds: 2),
        onTimeout: () => FirebaseAuth.instance.currentUser,
      );
  final bool lockEnabled = await settings.loadAppLockEnabled();
  final LockTimeout lockTimeout = await settings.loadLockTimeout();

  runApp(
    HabitFlowApp(
      onboardingSeen: onboardingSeen,
      notifications: notifications,
      settings: settings,
      themeMode: themeMode,
      initialUser: firstUser,
      lockEnabled: lockEnabled,
      lockTimeout: lockTimeout,
    ),
  );
}

/// Root widget: wires up app-wide state and the Material theme.
class HabitFlowApp extends StatelessWidget {
  const HabitFlowApp({
    super.key,
    required this.onboardingSeen,
    required this.notifications,
    required this.settings,
    required this.themeMode,
    required this.initialUser,
    required this.lockEnabled,
    required this.lockTimeout,
  });

  /// True when the first-launch intro was already completed on this device.
  final bool onboardingSeen;

  /// Shared notification service, created once in main().
  final NotificationService notifications;

  /// Shared settings service, created once in main().
  final SettingsService settings;

  /// Theme choice loaded from storage before the first frame.
  final ThemeMode themeMode;

  /// Sign-in state known before the first frame, used to start locked.
  final User? initialUser;

  /// App lock choice loaded before the first frame.
  final bool lockEnabled;

  /// App lock timeout loaded before the first frame.
  final LockTimeout lockTimeout;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // AuthService comes first because the two providers below read it.
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<HabitService>(create: (_) => HabitService()),
        Provider<CompletionService>(create: (_) => CompletionService()),
        Provider<CircleService>(create: (_) => CircleService()),
        Provider<ChatService>(create: (_) => ChatService()),
        Provider<ChatReadService>(create: (_) => ChatReadService()),
        Provider<ConnectivityService>(create: (_) => ConnectivityService()),
        // Already initialised in main(), so share the same instance.
        Provider<NotificationService>.value(value: notifications),
        Provider<SettingsService>.value(value: settings),

        // The saved theme choice, loaded before the first frame.
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(settings, themeMode),
        ),

        // Watches the phone's network connection for the offline banner and
        // the internet guards.
        ChangeNotifierProvider<ConnectivityProvider>(
          create: (context) => ConnectivityProvider(
            context.read<ConnectivityService>(),
          )..start(),
        ),

        // App lock state and the fingerprint / face / PIN prompt.
        ChangeNotifierProvider<AppLockProvider>(
          create: (_) => AppLockProvider(
            AppLockService(),
            settings,
            enabled: lockEnabled,
            timeout: lockTimeout,
            startLocked: lockEnabled && initialUser != null,
          ),
        ),

        // UI-facing auth state (loading flag, error message, results).
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(context.read<AuthService>()),
        ),

        // Exposes the current login state to the whole widget tree.
        // Firebase emits a new User on sign-in and null on sign-out.
        // initialData is known before the first frame, so a signed-in user
        // never flashes the login screen and the lock can start immediately.
        StreamProvider<User?>(
          create: (context) => context.read<AuthService>().authStateChanges,
          initialData: initialUser,
        ),

        // Follows the signed-in user and clears the profile on logout.
        ChangeNotifierProxyProvider<User?, ProfileProvider>(
          create: (context) => ProfileProvider(context.read<AuthService>()),
          update: (context, user, previous) {
            previous!.updateUser(user?.uid);
            return previous;
          },
        ),

        // Follows the signed-in user: loads that user's habits and clears
        // them again on logout.
        ChangeNotifierProxyProvider<User?, HabitProvider>(
          create: (context) => HabitProvider(context.read<HabitService>()),
          update: (context, user, previous) {
            previous!.updateUser(user?.uid);
            return previous;
          },
        ),

        // Follows both the signed-in user and the habit list, so it
        // subscribes to new habits and drops deleted ones.
        ChangeNotifierProxyProvider2<User?, HabitProvider, CompletionProvider>(
          create: (context) =>
              CompletionProvider(context.read<CompletionService>()),
          update: (context, user, habitProvider, previous) {
            previous!.updateHabits(user?.uid, habitProvider.habits);
            return previous;
          },
        ),

        // Reminders are derived from the habit list, so add, edit, delete and
        // logout are all handled in one place.
        ProxyProvider2<User?, HabitProvider, ReminderCoordinator>(
          // lazy: false is important: nothing reads this provider, so without
          // it the coordinator would never be created and never run.
          lazy: false,
          create: (context) =>
              ReminderCoordinator(context.read<NotificationService>()),
          update: (context, user, habitProvider, previous) {
            previous!.onChanged(
              uid: user?.uid,
              habits: habitProvider.habits,
              ready: !habitProvider.isLoading &&
                  habitProvider.errorMessage == null,
            );
            return previous;
          },
        ),

        // Circles the signed-in user belongs to.
        ChangeNotifierProxyProvider<User?, CircleProvider>(
          create: (context) => CircleProvider(context.read<CircleService>()),
          update: (context, user, previous) {
            previous!.updateUser(user?.uid);
            return previous;
          },
        ),

        // Follows the signed-in user and the circle list so unread dots stay
        // current.
        ChangeNotifierProxyProvider2<User?, CircleProvider, ChatProvider>(
          create: (context) => ChatProvider(
            context.read<ChatService>(),
            context.read<ChatReadService>(),
          ),
          update: (context, user, circleProvider, previous) {
            previous!.updateCircles(
              user?.uid,
              circleProvider.circles.map((circle) => circle.id).toList(),
              ready: !circleProvider.isLoading &&
                  circleProvider.errorMessage == null,
            );
            return previous;
          },
        ),

        // Stats are derived from the habit data, so they are pushed to the
        // cloud automatically whenever they change.
        ProxyProvider5<
          User?,
          ProfileProvider,
          HabitProvider,
          CompletionProvider,
          CircleProvider,
          CircleStatsCoordinator
        >(
          // lazy: false is important: nothing reads this provider, so without
          // it the coordinator would never be created and never run.
          lazy: false,
          create: (context) =>
              CircleStatsCoordinator(context.read<CircleService>()),
          update:
              (
                context,
                user,
                profileProvider,
                habitProvider,
                completionProvider,
                circleProvider,
                previous,
              ) {
                previous!.onChanged(
                  uid: user?.uid,
                  displayName: profileProvider.displayName(user),
                  habits: habitProvider.habits,
                  completedByHabit: <String, Set<String>>{
                    for (final habit in habitProvider.habits)
                      habit.id: completionProvider.keysFor(habit.id),
                  },
                  ready: !habitProvider.isLoading &&
                      habitProvider.errorMessage == null &&
                      !completionProvider.isLoading &&
                      completionProvider.errorMessage == null &&
                      !circleProvider.isLoading &&
                      circleProvider.errorMessage == null,
                  circleIds: circleProvider.circles
                      .map((circle) => circle.id)
                      .toList(),
                );
                return previous;
              },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'HabitFlow',
            // Hide the red debug ribbon in development screenshots.
            debugShowCheckedModeBanner: false,
            // Light and dark themes from lib/theme; the mode comes from the
            // user's saved choice (System, Light or Dark).
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.mode,
            // First launch shows the intro; afterwards AuthGate decides
            // between Login and Home.
            home: onboardingSeen ? const AuthGate() : const _OnboardingHost(),
            // Above the Navigator, so the lock covers every screen and sheet.
            // The system bars are tinted here, from the active theme tokens.
            builder: (context, child) {
              final AppTokens tokens = context.tokens;
              final bool isDark =
                  Theme.of(context).brightness == Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: tokens.background.withValues(alpha: 0),
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  statusBarBrightness: isDark
                      ? Brightness.dark
                      : Brightness.light,
                  systemNavigationBarColor: tokens.background,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  systemNavigationBarDividerColor:
                      tokens.background.withValues(alpha: 0),
                ),
                child: _AppLockBridge(
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Shows onboarding on first launch, then hands over to AuthGate.
class _OnboardingHost extends StatefulWidget {
  const _OnboardingHost();

  @override
  State<_OnboardingHost> createState() => _OnboardingHostState();
}

class _OnboardingHostState extends State<_OnboardingHost> {
  bool _finished = false;

  Future<void> _finishOnboarding() async {
    // Remember the choice, then continue even if storage failed.
    await OnboardingService().markOnboardingSeen();
    if (!mounted) {
      return;
    }
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return const AuthGate();
    }
    return OnboardingScreen(onFinished: _finishOnboarding);
  }
}

/// Watches the signed-in state and wraps the Navigator with the lock gate.
class _AppLockBridge extends StatelessWidget {
  const _AppLockBridge({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppLockGate(
      signedIn: context.watch<User?>() != null,
      child: child,
    );
  }
}
