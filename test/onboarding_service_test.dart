import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/onboarding_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    // Fresh in-memory storage for every test.
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('OnboardingService', () {
    test('hasSeenOnboarding is false on first launch', () async {
      expect(await OnboardingService().hasSeenOnboarding(), isFalse);
    });

    test('hasSeenOnboarding is true after markOnboardingSeen', () async {
      final OnboardingService service = OnboardingService();

      await service.markOnboardingSeen();

      expect(await service.hasSeenOnboarding(), isTrue);
    });
  });
}
