import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/providers/connectivity_provider.dart';
import 'package:habitflow/services/connectivity_service.dart';
import 'package:habitflow/widgets/connectivity_banner.dart';
import 'package:provider/provider.dart';

class FakeConnectivityService implements ConnectivityService {
  bool initial = true;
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
  testWidgets('shows offline, then reconnected, then hides', (tester) async {
    final FakeConnectivityService fake = FakeConnectivityService();
    final ConnectivityProvider provider = ConnectivityProvider(
      fake,
      offlineDelay: Duration.zero,
      reconnectedDisplay: const Duration(milliseconds: 300),
    );
    addTearDown(() async {
      provider.dispose();
      await fake.controller.close();
    });

    await provider.start();

    await tester.pumpWidget(
      ChangeNotifierProvider<ConnectivityProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const Scaffold(body: ConnectivityBanner()),
        ),
      ),
    );

    expect(find.textContaining("You're offline"), findsNothing);

    fake.controller.add(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.textContaining("You're offline"), findsOneWidget);

    fake.controller.add(true);
    await tester.pump();
    expect(find.text('Back online'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Back online'), findsNothing);
    expect(find.textContaining("You're offline"), findsNothing);
  });
}
