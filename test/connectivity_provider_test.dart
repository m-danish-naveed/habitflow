import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/connectivity_provider.dart';
import 'package:habitflow/services/connectivity_service.dart';

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this.initial = true});

  bool initial;
  bool throwOnCheck = false;
  final StreamController<bool> controller = StreamController<bool>.broadcast();

  @override
  Future<bool> checkOnline() async {
    if (throwOnCheck) {
      throw StateError('check failed');
    }
    return initial;
  }

  @override
  Stream<bool> get onlineStream => controller.stream;
}

void main() {
  late FakeConnectivityService fake;
  late ConnectivityProvider provider;
  bool disposed = false;

  void disposeProvider() {
    if (!disposed) {
      disposed = true;
      provider.dispose();
    }
  }

  ConnectivityProvider buildProvider() {
    return ConnectivityProvider(
      fake,
      offlineDelay: const Duration(milliseconds: 40),
      reconnectedDisplay: const Duration(milliseconds: 40),
    );
  }

  setUp(() {
    fake = FakeConnectivityService();
    disposed = false;
    provider = buildProvider();
  });

  tearDown(() async {
    disposeProvider();
    await fake.controller.close();
  });

  group('ConnectivityProvider startup', () {
    test('starts hidden and not offline', () async {
      await provider.start();

      expect(provider.isOffline, isFalse);
      expect(provider.bannerState, BannerState.hidden);
    });

    test('an offline start is immediate but the banner waits', () async {
      fake.initial = false;
      await provider.start();

      expect(provider.isOffline, isTrue);
      expect(provider.bannerState, BannerState.hidden);

      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(provider.bannerState, BannerState.offline);
    });

    test('a check error leaves the app online', () async {
      fake.throwOnCheck = true;
      await provider.start();

      expect(provider.isOffline, isFalse);
      expect(provider.bannerState, BannerState.hidden);
    });
  });

  group('ConnectivityProvider banner', () {
    test('a short drop never shows the banner', () async {
      await provider.start();

      fake.controller.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      fake.controller.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 70));

      expect(provider.bannerState, BannerState.hidden);
      expect(provider.isOffline, isFalse);
    });

    test('offline then online shows reconnected then hides', () async {
      await provider.start();

      fake.controller.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(provider.bannerState, BannerState.offline);

      fake.controller.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(provider.bannerState, BannerState.reconnected);

      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(provider.bannerState, BannerState.hidden);
    });

    test('going offline again during reconnected ends offline', () async {
      await provider.start();

      fake.controller.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(provider.bannerState, BannerState.offline);

      fake.controller.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(provider.bannerState, BannerState.reconnected);

      fake.controller.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 70));

      expect(provider.bannerState, BannerState.offline);
    });

    test('online while hidden stays hidden', () async {
      await provider.start();

      fake.controller.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(provider.bannerState, BannerState.hidden);
    });
  });

  test('events after dispose do not throw', () async {
    await provider.start();

    fake.controller.add(false);
    disposeProvider();
    fake.controller.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
}
