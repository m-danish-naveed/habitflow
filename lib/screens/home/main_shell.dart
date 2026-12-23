import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/chat_provider.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/connectivity_banner.dart';
import '../circles/circle_screen.dart';
import '../profile/profile_screen.dart';
import '../progress/progress_screen.dart';
import 'today_screen.dart';

/// App shell: four tabs kept alive by an IndexedStack.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const List<Widget> _tabs = <Widget>[
    TodayScreen(),
    ProgressScreen(),
    CircleScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final bool anyUnread = context.watch<ChatProvider>().anyUnread;
    final AppTokens tokens = context.tokens;

    Widget unreadIcon(IconData icon) {
      return Badge(
        isLabelVisible: anyUnread,
        backgroundColor: tokens.primary,
        child: Icon(icon),
      );
    }

    return Scaffold(
      // IndexedStack keeps each tab's scroll position and state alive.
      body: IndexedStack(index: _index, children: _tabs),
      // Above the bar so it never collides with the status bar or the
      // screens' own SafeArea.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ConnectivityBanner(),
          DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.background,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (index) {
                setState(() => _index = index);
              },
              destinations: <Widget>[
                const NavigationDestination(
                  icon: Icon(Icons.today_outlined),
                  selectedIcon: Icon(Icons.today_rounded),
                  label: 'Today',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart_rounded),
                  label: 'Progress',
                ),
                NavigationDestination(
                  icon: unreadIcon(Icons.groups_outlined),
                  selectedIcon: unreadIcon(Icons.groups_rounded),
                  label: 'Circle',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
