import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../widgets/app_lock_card.dart';

/// App lock settings page.
class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x16,
            Insets.screenH,
            Gap.x40,
          ),
          children: const [AppLockCard()],
        ),
      ),
    );
  }
}
