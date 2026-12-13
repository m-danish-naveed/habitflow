import 'package:flutter/material.dart';

import '../../widgets/reminders_card.dart';

/// Notification permission and reminder status page.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: const [RemindersCard()],
        ),
      ),
    );
  }
}
