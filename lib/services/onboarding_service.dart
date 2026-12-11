import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the first-launch onboarding was already completed.
/// The only place that touches SharedPreferences for this feature.
class OnboardingService {
  static const String _key = 'onboarding_seen';

  /// True once onboarding has been completed.
  /// A storage error returns true so the user is never trapped in the intro
  /// forever because of a device problem.
  Future<bool> hasSeenOnboarding() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } catch (_) {
      return true;
    }
  }

  /// Stores that onboarding finished.
  /// A storage error is ignored on purpose: worst case the intro shows again.
  Future<void> markOnboardingSeen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {
      // Nothing to do: the user simply sees the intro once more.
    }
  }
}
